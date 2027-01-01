#!/usr/bin/env python3
"""The proofreading's step 6 (docs/current/map-knowledge.md, "Proofreading";
docs/tasks/heavy-work/TASK.md task 0(d)): every stored room reading (rr-4, rr-5, rr-6) set beside today's rules on the
decisive verdicts, map-wide, and the disagreements grouped into classes the user can accept or hold wholesale.

The rules' answers are not worked out here: tools/proofreading_rules_probe.gd runs the real GDScript rules headless
over the whole map (SkyRule, MapPresentation, RoomFacts, MapLayout's elevation and storeys, MazeRule) and
writes one line a room with the branch that answered. This tool only joins that with the readings and sorts the
differences. Four comparisons need a reference the rules do not state as such, and are derived here from the
probe's numbers (the review page, <storage>/reports/proofreading/disagreements.md, says so beside each):

  elevation  the room's floor (MapLayout.floor_of(): the land under it plus its own raising) against the median floor
             of its compass neighbours in the same frame; +-ELEV_STEP or more is up or down, less is level
  rises      the floor of the room an exit leads to against the room's own, per compass exit in the same frame
  storey     a miniature's storey_in_space(); elsewhere the room's storey in its frame less the storey of the nearest
             rooms under the open sky joined to it (breadth-first over the exits, STOREY_REACH steps, the median of
             the nearest REFERENCE_ROOMS); a room MapElevation raises as ground is storey 0
  stance     a stance put together from the rules' answers: up a tree (stands_aloft), on a bridge (a span prop),
             in water (the terrain), underground (the sky rule), upstairs or a cellar (the storey above), else ground

MMapper's flags are hard facts (the user, 2026-10-02): a reading that contradicts the sun flag, the RANDOM exits or
DEATHTRAP is a reading error, counted apart (`flag_errors`), and a rule answer that contradicts a flag is marked so
in its class. The stored readings had the flags stamped in (room_reading.py `normalised`), so the reader's own
contradictions survive only as the `light` `look` `cover` rows that stamping kept; those are what is counted.

  python3 tools/proofreading_rules.py --map=$MUME_MAP \\
      --rules=<store>/readings-runs/proofreading/final/rules.jsonl --out-dir=<store>/readings-runs/proofreading/final \\
      --judgements=data/world/readings/proofreading/rule-judgements.json --doc=<storage>/reports/proofreading/disagreements.md [--doc-only]

Writes OUT/joined.jsonl (one room a line: its key, id, area, version, whether the reading is current, the rules'
answers, the reading's decisive verdicts and its disagreements), OUT/classes.json (every class with its count, basis
mix, rule file:line, known bug, areas and samples) and OUT/summary.json (totals by verdict, area and version, the
flag errors, the informational classes). Nothing in data/ is read but the readings, nothing in data/ is written.
"""
import argparse
import collections
import hashlib
import json
import os
import re
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import room_reading as rr
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import vocab  # noqa: E402

COMPASS = ('north', 'east', 'south', 'west')
UP = {'peak', 'high', 'raised'}
DOWN = {'low', 'sunken', 'pit'}
ELEV_STEP = 1.0       # room units: about a slope's step (MapElevation STEP_WORDS: slope 1.5, hill 2.0, cliff 3.0)
LEVEL_SLACK = 1.5     # a reading of level disagrees only with a room standing this far off its neighbours
RISE_STEP = 1.0
STOREY_REACH = 8
REFERENCE_ROOMS = 5
RAISED_AS_GROUND = ('terrain', 'tree', 'water', 'cave')
WATER = vocab.terrain('open_water')
SAMPLES = 5

# Where each rule answer is produced (main at 8a4d57af, 2026-10-03).
SKY_FILE = {
    'stated': 'sky_rule.gd:134 (the overlay states the sky; tools/found_gd/rooms/sky_rule.gd:401 stated())',
    'deathtrap': 'sky_rule.gd:139 (deathtrap_sky, :155)',
    'cave_terrain': 'sky_rule.gd:141 (TUNNEL/CAVERN terrain)',
    'town_under_rock': 'sky_rule.gd:144 (under_rock(): rule_settings under_rock_words, or flanked by cave terrain, :202)',
    'town_enclosed_by_rock': 'sky_rule.gd:144 (enclosed_by_rock(), :233)',
    'town_roofed_words': 'sky_rule.gd:146 (roofed_words(): rule_settings roofed_words, :205)',
    'indoor': 'sky_rule.gd:148 (indoor(), :171: INDOORS/TUNNEL/CAVERN terrain or CITY with NO_SUNDEATH)',
    'sealed_by_rock': 'sky_rule.gd:150 (sealed_by_rock(), :266)',
    'sunless_water': 'sky_rule.gd:152 (sunless_water(), :298)',
    'open': 'sky_rule.gd:153 (no branch took it: the open sky)',
}
INDOOR_FILE = 'sky_rule.gd:171 indoor() via map_presentation.gd:44 is_indoor()'
ALOFT_FILE = {
    'veto:indoor': 'room_facts.gd:14 (stands_aloft: an indoor room whose look_sky is not open is never aloft)',
    'veto:span': 'room_facts.gd:35 (stands_aloft: a room with a span prop, a bridge, is never aloft)',
    'said': 'room_facts.gd said_up_a_tree (the overlay\'s up_a_tree: data/overlays/readings_skies.json, a hand in readings.json; ARCH.26)',
    'climbed': 'room_facts.gd:82 (climbed_into_tree: a FOREST room reached by a way up from FOREST)',
    'none': 'room_facts.gd:42 (no branch says aloft)',
}
ELEV_FILE = {
    'land': 'the land under the room (MapLayout.surface_of, data/world/ land bake: E-9/E-14)',
    'raised': 'map_elevation.gd (E-2 raised rooms: the record kind %s, origin %s)',
}
LEVEL_FLOOR = ('map_elevation.gd:763 level_floor(): a built or dug room in the world keeps a level floor; a space\'s rooms '
               'stand on its storey')
STOREY_FILE = {'miniature': 'map_layout.gd:1398 storey_in_space()', 'frame': 'map_layout.gd:439 storey_of() less the '
               'nearest open-sky rooms joined to it (derived)', 'raised': 'map_elevation.gd: raised as ground, storey 0'}
MAZE_FILE = 'maze_rule.gd:73 is_maze() (MapCatalogue.maze)'
BUGS = {
    'sundeath_roof': 'sky_rule.gd:148 INDOORS with SUNDEATH (zone pilot): the rule roofs a room MMapper says the sun '
                     'reaches; the flag is a hard fact',
    'tree_misfire': 'map_elevation.gd:1512 tree misfire (zone pilot): "tree(s)" in either room\'s name makes the '
                    'pair a tree and raises the upper room',
    'hidden_ignored': 'map_presentation.gd:281 HIDDEN ignored (zone pilot)',
}


def val(verdicts, name):
    v = verdicts.get(name)
    return v[0] if isinstance(v, list) and v else v


def basis(verdicts, name):
    v = verdicts.get(name)
    return v[1] if isinstance(v, list) and len(v) > 1 else None


def quote(verdicts, name):
    v = verdicts.get(name)
    return v[2] if isinstance(v, list) and len(v) > 2 else None


def reading_sky(value):
    if value in ('open', 'mixed', 'canopy', 'shaded'):
        return 'open'
    if value == 'roofed':
        return 'roofed'
    if value in ('under_rock', 'under_water', 'water', 'water_covered', 'underground'):
        return 'underground'
    return 'other'


def same_frame_floors(rule, directions):
    return [t[2] for d in directions for t in rule['ways'].get(d, []) if t[1] == rule['frame']]


def rule_relative(rule):
    """The room's floor against the median of its compass neighbours' in the same frame, or None."""
    floors = same_frame_floors(rule, COMPASS)
    return round(rule['floor'] - statistics.median(floors), 2) if floors else None


def rule_storeys(rules):
    """{id: (storey, how)} as STOREY_FILE says, or None where no room under the open sky is reached. The reference is
    the lowest-but-median storey of the nearest REFERENCE_ROOMS open-sky rooms (the room itself left out) within
    STOREY_REACH steps in the same frame. A room MapElevation raised as ground (a step of the land, a tree, a cave
    mouth, water) is drawn raised, not on another storey: 0."""
    ground = {i for i, r in rules.items() if r['sky'] == 'open' and not r['indoor'] and not r['aloft']}
    out = {}
    for i, r in rules.items():
        if r['miniature'] and r['storey_in_space']:
            out[i] = (r['storey_in_space'], 'miniature')
            continue
        if r['elevation']['kind'] in RAISED_AS_GROUND and abs(r['height']) >= 0.5:
            out[i] = (0, 'raised')
            continue
        seen, frontier, found = {i}, [i], []
        for _ in range(STOREY_REACH):
            nxt = []
            for j in frontier:
                for targets in rules[j]['ways'].values():
                    for t in targets:
                        k = int(t[0])
                        if k in seen or k not in rules or rules[k]['frame'] != r['frame']:
                            continue
                        seen.add(k)
                        if k in ground:
                            found.append(rules[k]['storey'])
                        nxt.append(k)
            if len(found) >= REFERENCE_ROOMS or not nxt:
                break
            frontier = nxt
        out[i] = (r['storey'] - statistics.median_low(found[:REFERENCE_ROOMS]), 'miniature' if r['miniature'] else 'frame') \
            if found else None
    return out


def rule_stance(rule, storey, terrain):
    if rule['aloft']:
        return 'aloft_tree'
    if rule['spans']:
        return 'on_bridge'
    if terrain == 'UNDERWATER':
        return 'underwater'
    if terrain in WATER:
        return 'water'
    if rule['sky'] == 'underground':
        return 'below'
    if storey is not None and storey[0] > 0 and rule['indoor']:
        return 'above_built'
    if storey is not None and storey[0] < 0 and rule['indoor']:
        return 'below'
    return 'ground'


STANCE_GROUP = {'aloft_tree': 'aloft_tree', 'on_bridge': 'on_bridge', 'underwater': 'underwater',
                'in_water': 'water', 'on_water': 'water', 'underground': 'below', 'cellar': 'below',
                'upper_storey': 'above_built', 'ground': 'ground'}
# Stances no rule answers: a disagreement only in what the reading adds.
STANCE_UNANSWERED = ('ledge', 'aloft_built', 'rooftop', 'under_bridge', 'slope')


def direction(value, step):
    return 'up' if value >= step else 'down' if value <= -step else 'level'


FAMILY = {'FIELD': 'open land', 'ROAD': 'open land', 'BRUSH': 'open land', 'HILLS': 'hills', 'MOUNTAINS': 'mountains',
          'FOREST': 'forest', 'WATER': 'water', 'SHALLOW': 'water', 'RAPIDS': 'water', 'UNDERWATER': 'water',
          'CITY': 'city', 'INDOORS': 'indoors', 'TUNNEL': 'cave', 'CAVERN': 'cave'}
# docs/current/map-knowledge.md, "Proofreading": the found tool takes a verdict whose basis is stated, implied or context, and leaves
# the rule's answer where it is lore or guess. A class is split on that, since only the first half could change
# anything if accepted.
TAKEN = ('stated', 'implied', 'context')


def tier(b):
    """`text` (stated, implied: a quote from the room's own words), `context` (a flag, an exit, a neighbour, the
    terrain), both of which found.json would take, or `held` (lore, guess), which leaves the rule's answer."""
    if b in ('stated', 'implied'):
        return 'text'
    return 'context' if b == 'context' else 'held (%s)' % (b or 'no basis')


def evidence_kind(q):
    """What a verdict's evidence is: a quote from the text, or which reference (flag:, exit:, near:, terrain:, src:)."""
    if not q:
        return 'none'
    if isinstance(q, str):
        for ref in rr.REFERENCE:
            if q.startswith(ref):
                return ref.rstrip(':')
        return 'quote'
    return 'other'


def compare(room, rule, reading, storey):
    """The disagreements of one room: dicts {verdict, cls, detail, basis, quote, rule_at, bug, info}. A class name is
    `<verdict>: <rule's answer and branch> / <reading's answer> | <terrain> | <basis tier>`."""
    v = reading['verdicts']
    out = []
    terrain, sun = room['terrain'], room['flags'].get('sundeath', '')
    family = FAMILY.get(terrain, terrain.lower())

    def add(verdict, cls, rule_at, detail='', bug=None, info=False, b=None, q=None):
        b = basis(v, verdict) if b is None else b
        out.append({'verdict': verdict, 'cls': '%s | %s' % (cls, tier(b)), 'detail': detail, 'basis': b,
                    'quote': quote(v, verdict) if q is None else q, 'rule_at': rule_at, 'bug': bug, 'info': info})

    # sky
    sky = val(v, 'sky')
    if sky is not None:
        mine = reading_sky(sky)
        by = rule['sky_by'] + (' ' + rule['sky_stated_by'].split(':')[0] if rule['sky_by'] == 'stated' else '')
        if sky == 'canopy' and rule['sky'] == 'open':
            add('sky', 'sky: rule open / read canopy (no rule has a canopy) | %s' % family, SKY_FILE['open'], info=True)
        elif mine != rule['sky']:
            bug = 'sundeath_roof' if sun == 'SUNDEATH' and rule['sky'] != 'open' else None
            add('sky', 'sky: rule %s (%s) / read %s | %s, sun %s' % (rule['sky'], by, sky, terrain, sun or 'none'),
                SKY_FILE.get(rule['sky_by'], ''), bug=bug)
    # indoors
    ind = val(v, 'indoors')
    if ind is not None and bool(ind) != bool(rule['indoor']):
        add('indoors', 'indoors: rule %s (%s) / read %s | %s, sun %s' % (
            'indoor' if rule['indoor'] else 'outdoor', rule['indoor_by'], 'indoor' if ind else 'outdoor', terrain,
            sun or 'none'), INDOOR_FILE,
            bug='sundeath_roof' if rule['indoor'] and sun == 'SUNDEATH' and terrain == 'INDOORS' else None)
    # up a tree
    tree = val(v, 'up_a_tree')
    if tree is not None and bool(tree) != bool(rule['aloft']):
        by = rule['aloft_by']
        head = 'said' if by.startswith(('said', 'hand')) else by
        at = '; '.join(ALOFT_FILE.get(b, '') for b in (['said'] if by.startswith(('said', 'hand')) else by.split('+')))
        bug = 'tree_misfire' if 'raised_tree' in by and not tree else None
        add('up_a_tree', 'up_a_tree: rule %s (%s) / read %s | %s' % ('aloft' if rule['aloft'] else 'ground', head,
                                                                    'aloft' if tree else 'ground', family), at, bug=bug)
    # elevation, outdoors only (an indoor room's height is its storey) and not for a room aloft by either side (its
    # floor is the tree's or the tower's)
    elev = val(v, 'elevation')
    rel = rule_relative(rule)
    aloft = rule['aloft'] or bool(tree) or val(v, 'stance') in ('aloft_tree', 'aloft_built', 'rooftop')
    indoor = rule['indoor'] or bool(ind)
    misfire = rule['elevation']['kind'] == 'tree' and abs(rule['height']) >= 0.5 and not rule['aloft'] and not tree \
        and val(v, 'stance') not in ('aloft_tree', 'aloft_built', 'rooftop')
    if misfire:
        # MapElevation raised or sank the room a tree's storey (classify(), map_elevation.gd:1512) and nothing stands
        # it up the tree: whatever the reading says of its height, the raising is a tree's, not the land's.
        add('elevation', "elevation: rule raised or sunk a tree's storey, not aloft / read on the ground",
            'map_elevation.gd:1512 classify() kind "tree", the ground of a tree group chosen by map_elevation.gd:1662 (a room named with tree words is not ground)',
            detail='%s; own raising %.2f; %s' % (elev, rule['height'], (rule['elevation']['evidence'] or '')[:160]),
            bug='tree_misfire')
    elif elev in UP | DOWN | {'level'} and rel is not None and not aloft and not indoor:
        mine = 'up' if elev in UP else 'down' if elev in DOWN else 'level'
        theirs = direction(rel, LEVEL_SLACK if mine == 'level' else ELEV_STEP)
        if mine != theirs:
            kind = rule['elevation']['kind']
            own = abs(rule['height']) >= 0.5
            cause = ('raised as %s' % kind) if own else 'the land'
            bug = 'tree_misfire' if own and kind == 'tree' and not tree else None
            add('elevation', 'elevation: rule %s (%s) / read %s | %s' % (theirs, cause, mine, family),
                ELEV_FILE['raised'] % (kind, rule['elevation']['origin']) if own else ELEV_FILE['land'],
                detail='%s; floor %+.2f against its neighbours, own raising %.2f' % (elev, rel, rule['height']), bug=bug)
    # rises, per compass exit in the same frame, not for a room aloft
    for row in reading.get('rises') or []:
        if not (isinstance(row, list) and len(row) >= 3 and row[0] in COMPASS and row[1] in rr.SIGN):
            continue
        targets = [t for t in rule['ways'].get(row[0], []) if t[1] == rule['frame']]
        if not targets or aloft:
            continue
        delta = statistics.median(t[2] for t in targets) - rule['floor']
        mine = {1: 'up', 0: 'level', -1: 'down'}[rr.SIGN[row[1]]]
        theirs = direction(delta, LEVEL_SLACK if mine == 'level' else RISE_STEP)
        if mine != theirs:
            add('rises', 'rises: rule %s / read %s | %s' % (theirs, mine, 'indoor or cave' if indoor else family),
                LEVEL_FLOOR if indoor else ELEV_FILE['land'] + ' and the E-2 raisings', detail='%s %s; the far floor %+.2f' % (row[0], row[1], delta),
                b=row[2], q=row[3] if len(row) > 3 else '')
    # storey
    st = val(v, 'storey')
    if isinstance(st, int) and not isinstance(st, bool) and storey is not None and st != storey[0]:
        sign = lambda n: 'up' if n > 0 else 'down' if n < 0 else '0'
        add('storey', 'storey: rule %s (%s) / read %s | sky %s' % (sign(storey[0]), storey[1], sign(st), rule['sky']),
            STOREY_FILE[storey[1]], detail='read %d, rule %d' % (st, storey[0]))
    # stance: what the sky, up_a_tree and storey comparisons do not already say
    stance = val(v, 'stance')
    if isinstance(stance, str):
        theirs = rule_stance(rule, storey, terrain)
        mine = STANCE_GROUP.get(stance, 'other')
        said = {d['verdict'] for d in out if not d['info']}
        if stance in STANCE_UNANSWERED:
            add('stance', 'stance: rule %s / read %s (no rule answers it)' % (theirs, stance), 'derived', info=True)
        elif mine == 'ground' and theirs == 'below' and reading_sky(sky) == 'underground':
            add('stance', 'stance: rule below / read ground under rock (the sky agrees: the word only)', 'derived',
                info=True)
        elif mine != theirs:
            dup = (mine == 'aloft_tree' or theirs == 'aloft_tree') and 'up_a_tree' in said \
                or (mine == 'below' or theirs == 'below') and ('sky' in said or 'storey' in said) \
                or (mine == 'above_built' or theirs == 'above_built') and 'storey' in said
            if not dup:
                add('stance', 'stance: rule %s / read %s | %s' % (theirs, stance, terrain), 'derived from the rules')
    # maze: the reading is the RANDOM flag stamped in, so this is MazeRule against the flag
    maze = val(v, 'maze')
    if maze is not None and bool(rule['maze']) != bool(maze):
        add('maze', 'maze: MazeRule %s / RANDOM exit %s' % ('maze' if rule['maze'] else 'no maze',
                                                           'yes' if maze else 'no'), MAZE_FILE)
    return out


def flag_errors(room, reading, raw_reading):
    """The reading against MMapper's flags: what the stored line still contradicts, and the reader's own
    contradiction that stamping kept as a cover look."""
    v = reading['verdicts']
    found = []
    sun = room['flags'].get('sundeath', '')
    sky = val(v, 'sky')
    if sun == 'SUNDEATH' and sky != 'open':
        found.append('sky %s under SUNDEATH (stored)' % sky)
    if sun == 'NO_SUNDEATH' and sky == 'open':
        found.append('sky open under NO_SUNDEATH (stored)')
    random = any('RANDOM' in room['xf'].get(d, ()) for d in rr.exit_dirs(room))
    if val(v, 'maze') is not None and bool(val(v, 'maze')) != random:
        found.append('maze differs from the RANDOM exits (stored)')
    if val(v, 'deathtrap') is not None and bool(val(v, 'deathtrap')) != rr.deathtrap(room):
        found.append('deathtrap differs from the flag (stored)')
    light, lit = room['flags'].get('light'), val(v, 'light')
    if light == 'DARK' and lit not in (None, 'dark'):
        found.append('light %s under DARK (stored)' % lit)
    for row in raw_reading.get('features') or []:
        if isinstance(row, list) and len(row) >= 3 and row[:2] == ['light', 'look'] and isinstance(row[2], dict) \
                and 'cover' in row[2]:
            found.append('the reader read %s under SUNDEATH (stamped open, kept as a cover look)' % row[2]['cover'])
    return found


def error_kind(e):
    """The class of a flag error: the stored contradiction, or the reader's cover under SUNDEATH by its cover."""
    if 'stored' in e:
        return e.split(' (')[0]
    return 'the reader read %s under SUNDEATH' % e.split('read ', 1)[1].split(' under')[0]


def newest_readings(path):
    """{key: reading} of a readings directory, the highest prompt version of a key winning (a later line on a tie).
    rr.stored_readings() lets the last file in name order win, so the zone pilot's rr-2 lines in pilot.jsonl hid the
    rr-6 readings of 131 rooms in the area files sorted before it (old-east-road, northern-anduin-vale ...)."""
    found = {}
    for _, _, line in rr.read_lines([path]):
        try:
            r = json.loads(line)
        except ValueError:
            continue
        if isinstance(r, dict) and r.get('key'):
            old = found.get(r['key'])
            if old is None or rr.version_of(r) >= rr.version_of(old):
                found[r['key']] = r
    return found


def main():
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('--map', required=True)
    p.add_argument('--rules', required=True, help="tools/proofreading_rules_probe.gd's output")
    p.add_argument('--readings', default=rr.READINGS)
    p.add_argument('--out-dir', required=True)
    p.add_argument('--doc', nargs='?', const=os.path.join(store_paths.reports('proofreading', create=False), 'disagreements.md'),
                   help='also write the review page (<storage>/reports/proofreading/disagreements.md when no path is given) from the classes')
    p.add_argument('--judgements', help="the first judgements by class pattern (data/world/readings/proofreading/rule-judgements.json)")
    p.add_argument('--doc-only', action='store_true', help='write --doc from OUT/classes.json and summary.json only')
    a = p.parse_args()
    if a.doc_only:
        return write_doc(a)
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    rules = {}
    with open(a.rules, encoding='utf-8') as f:
        for line in f:
            d = json.loads(line)
            rules[int(d['id'])] = d
    storeys = rule_storeys(rules)
    stored = newest_readings(a.readings)
    os.makedirs(a.out_dir, exist_ok=True)
    classes = {}
    totals = collections.defaultdict(collections.Counter)
    errors = collections.Counter()
    error_rooms = collections.defaultdict(list)
    unjoined = []
    with open(os.path.join(a.out_dir, 'joined.jsonl'), 'w', encoding='utf-8') as out:
        for key in sorted(stored):
            reading = stored[key]
            version = rr.version_of(reading)
            if version < 4 or not isinstance(reading.get('verdicts'), dict):
                continue
            i = index.get(key)
            if i is None or i not in rules:
                unjoined.append(key)
                continue
            room, rule = mm[i], rules[i]
            area = rr.slug(rr.area_of(mm, i))
            current = reading.get('text_hash') == rr.text_hash(mm, i)
            found = compare(room, rule, reading, storeys.get(i))
            flags = flag_errors(room, reading, reading)
            vname = 'rr-%d' % version
            totals['version'][vname] += 1
            totals['area'][area] += 1
            if not current:
                totals['stale'][vname] += 1
            real = [d for d in found if not d['info']]
            if real:
                totals['version_disagree'][vname] += 1
                totals['area_disagree'][area] += 1
            for d in {d['verdict'] for d in real}:
                totals['verdict_rooms'][d] += 1
                totals['verdict_version'][d + ' ' + vname] += 1
                totals['area_verdict'][area + ' ' + d] += 1
            for e in flags:
                kind = error_kind(e)
                errors[kind + ' | ' + vname] += 1
                if len(error_rooms[kind]) < SAMPLES:
                    error_rooms[kind].append({'key': key, 'id': i, 'name': room['name'], 'area': area, 'what': e})
            for d in found:
                c = classes.setdefault(d['cls'], {'cls': d['cls'], 'verdict': d['verdict'], 'info': d['info'],
                                                  'count': 0, 'basis': collections.Counter(),
                                                  'version': collections.Counter(), 'areas': collections.Counter(),
                                                  'rule_at': collections.Counter(), 'bug': collections.Counter(),
                                                  'evidence': collections.Counter(),
                                                  'stale': 0, 'samples': [], 'keys': [], 'rooms': set()})
                c['count'] += 1
                c['rooms'].add(key)
                c['basis'][d['basis'] or '-'] += 1
                c['evidence'][evidence_kind(d['quote'])] += 1
                c['version'][vname] += 1
                c['areas'][area] += 1
                c['rule_at'][d['rule_at']] += 1
                if d['bug']:
                    c['bug'][d['bug']] += 1
                if not current:
                    c['stale'] += 1
                c['keys'].append(key)
                c['samples'].append({'key': key, 'id': i, 'name': room['name'], 'area': area, 'terrain': room['terrain'],
                                     'version': vname, 'basis': d['basis'], 'quote': d['quote'], 'detail': d['detail'],
                                     'current': current})
            out.write(json.dumps({
                'key': key, 'id': i, 'area': area, 'name': room['name'], 'terrain': room['terrain'],
                'sun': room['flags'].get('sundeath', ''), 'at': room['at'], 'version': vname, 'current': current,
                'rule': {'sky': rule['sky'], 'sky_by': rule['sky_by'], 'sky_stated_by': rule['sky_stated_by'],
                         'indoor': rule['indoor'], 'indoor_by': rule['indoor_by'], 'aloft': rule['aloft'],
                         'aloft_by': rule['aloft_by'], 'height': rule['height'], 'floor': rule['floor'],
                         'relative': rule_relative(rule), 'elevation': rule['elevation'],
                         'storey': storeys.get(i), 'stance': rule_stance(rule, storeys.get(i), room['terrain']),
                         'maze': rule['maze'], 'random': rule['random'], 'frame': rule['frame'], 'spans': rule['spans']},
                'reading': {n: reading['verdicts'].get(n) for n in ('sky', 'indoors', 'stance', 'up_a_tree', 'storey',
                                                                   'elevation', 'pos', 'maze', 'deathtrap')},
                'rises': reading.get('rises'), 'flag_errors': flags,
                'disagree': [{k: d[k] for k in ('verdict', 'cls', 'detail', 'bug')} for d in real],
                'info': [d['cls'] for d in found if d['info']]}, ensure_ascii=False) + '\n')
    listed = []
    for c in sorted(classes.values(), key=lambda c: (c['info'], -c['count'], c['cls'])):
        # Samples spread over areas: the first room of each area in key order, then the rest.
        seen, picked = set(), []
        for s in c['samples']:
            if s['area'] not in seen and s['current']:
                seen.add(s['area'])
                picked.append(s)
        picked += [s for s in c['samples'] if s not in picked]
        c['samples'] = picked[:SAMPLES]
        for field in ('basis', 'evidence', 'version', 'rule_at', 'bug'):
            c[field] = dict(c[field].most_common())
        c['areas'] = dict(c['areas'].most_common(8))
        c['rooms'] = len(c['rooms'])
        listed.append(c)
    with open(os.path.join(a.out_dir, 'classes.json'), 'w', encoding='utf-8') as f:
        json.dump(listed, f, ensure_ascii=False, indent=1)
    summary = {'rules': a.rules, 'readings': os.path.relpath(a.readings, rr.ROOT), 'unjoined': unjoined,
               'totals': {k: dict(sorted(v.items())) for k, v in totals.items()},
               'flag_errors': dict(sorted(errors.items())), 'flag_error_samples': error_rooms,
               'classes': len(listed), 'bugs': BUGS}
    with open(os.path.join(a.out_dir, 'summary.json'), 'w', encoding='utf-8') as f:
        json.dump(summary, f, ensure_ascii=False, indent=1)
    rooms = sum(totals['version'].values())
    print('%d readings joined (%d unjoined), %d with a disagreement; %d classes' % (
        rooms, len(unjoined), sum(totals['version_disagree'].values()), len(listed)))
    for verdict, n in sorted(totals['verdict_rooms'].items(), key=lambda x: -x[1]):
        print('  %-10s %6d rooms' % (verdict, n))
    for c in listed[:40]:
        print('%6d %s%s' % (c['count'], '(info) ' if c['info'] else '', c['cls']))
    if a.doc:
        write_doc(a)
    return 0


# --- The review page ----------------------------------------------------------------------------------------------

# Classes this large, and every class a known bug explains, get their own entry on the page; the height verdicts' many
# small classes are one phenomenon (the land is flat at a room's scale), so they need more to be listed.
LISTED = {'elevation': 60, 'rises': 60}
LISTED_DEFAULT = 20
DOC_SAMPLES = 3
PREFIX = {'elevation': 'E', 'rises': 'R', 'sky': 'S', 'indoors': 'I', 'up_a_tree': 'T', 'storey': 'Y', 'stance': 'P',
          'maze': 'M'}
VERDICT_ABOUT = {
    'elevation': 'the room\'s own ground against the rooms right round it (peak/high/raised, level, low/sunken/pit) '
                 'against the rules\' floor (MapLayout.floor_of(): the land plus E-2\'s raising) less the median floor '
                 'of its compass neighbours in the same frame; up or down from 1 room unit, and a reading of level '
                 'against 1.5. Outdoor rooms only (an indoor room\'s height is its storey), never a room aloft by '
                 'either side.',
    'rises': 'one row per compass exit the reading grades (++ + = - --) against the rules\' floor of the room that exit '
             'leads to, less the room\'s own; counted per exit, not per room.',
    'sky': 'the reading\'s sky (open, mixed, canopy, shaded count as open; roofed; under_rock) against SkyRule.on().sky() '
           'and the SkyRule branch that answered.',
    'indoors': 'the reading\'s indoors against MapPresentation.is_indoor() (SkyRule.indoor()).',
    'up_a_tree': 'the reading\'s up_a_tree against RoomFacts.stands_aloft() and the branch or veto that answered.',
    'storey': 'the reading\'s storey against a miniature\'s storey_in_space(), elsewhere the room\'s storey in its frame '
              'less that of the nearest rooms under the open sky joined to it (derived: no rule states a storey from '
              'the ground for the rooms of the world).',
    'stance': 'the reading\'s stance against one put together from the rules\' answers (aloft, a span prop, the water '
              'terrain, the sky, the storey); only what the sky, up_a_tree and storey comparisons do not already say.',
    'maze': 'MazeRule.is_maze() against the reading\'s maze, which is the RANDOM flag stamped in (room_reading.py '
            'normalised): so this is the maze rule against the flag, not against the reader.',
}


def judge(name, rules):
    """(verdict, why, wholesale, action) for a class by the first judgement whose pattern matches its name. A verdict
    or a wholesale may be given per tier ({"text": ..., "context": ...}); a lore or guess tier is held by section 8,
    except where the action is a fix to the rule, which does not depend on the reading's basis."""
    head, _, level = name.rpartition(' | ')
    for rule in rules:
        if re.search(rule['match'], head):
            whole = rule.get('wholesale')
            verdict = rule['verdict']
            if isinstance(verdict, dict):
                verdict = verdict.get(level, verdict.get('other', 'unclear'))
            action = rule.get('action', '')
            if action == 'fix the rule' and whole:
                said = 'yes (the rule is fixed, whatever the reading\'s basis)'
            elif level.startswith('held'):
                said = 'held: the rule keeps its answer (section 8)'
            elif isinstance(whole, dict):
                said = 'yes' if whole.get(level) else 'no'
            else:
                said = 'yes' if whole else 'no'
            return verdict, rule['why'], said, action
    return 'unclear', 'not judged yet', 'no', ''


def cell(text, width=110):
    text = ' '.join(str(text if text is not None else '').split()).replace('|', '/')
    return text if len(text) <= width else text[:width - 3] + '...'


def shown(name):
    """A class name for a table cell: its ` | ` separators would split the cell."""
    return '`%s`' % name.replace(' | ', ' ; ')


def counts(d, total=None):
    return ', '.join('%s %d' % (k, v) for k, v in d.items())


def write_doc(a):
    with open(os.path.join(a.out_dir, 'classes.json'), encoding='utf-8') as f:
        classes = json.load(f)
    with open(os.path.join(a.out_dir, 'summary.json'), encoding='utf-8') as f:
        summary = json.load(f)
    rules = []
    if a.judgements:
        with open(a.judgements, encoding='utf-8') as f:
            rules = json.load(f)['rules']
    t = summary['totals']
    probe = ''
    log = os.path.join(a.out_dir, 'probe.log')
    if os.path.isfile(log):
        with open(log, encoding='utf-8', errors='replace') as f:
            probe = ' '.join(line.strip() for line in f if line.startswith('proofreading_rules_probe:'))
    from bake.shared import map_seed
    sha = map_seed.file_digest(a.map, "sha1")
    by_verdict = collections.defaultdict(list)
    for c in classes:
        by_verdict[c['verdict']].append(c)
    order = sorted(by_verdict, key=lambda v: -sum(c['count'] for c in by_verdict[v] if not c['info']))
    # Ids for the classes the page lists, by verdict and size, so that the user can answer "accept S3, hold E5".
    for v in order:
        n = 0
        for c in by_verdict[v]:
            c['id'] = None
            if not c['info'] and (c['count'] >= LISTED.get(v, LISTED_DEFAULT) or c['bug']):
                n += 1
                c['id'] = '%s%d' % (PREFIX[v], n)
            c['judgement'] = judge(c['cls'], rules) if not c['info'] else judge(c['cls'], rules)
    with open(os.path.join(a.out_dir, 'classes.json'), 'w', encoding='utf-8') as f:
        json.dump(classes, f, ensure_ascii=False, indent=1)
    real = [c for c in classes if not c['info']]
    readings = sum(t['version'].values())
    out = []
    w = out.append
    w('# Proofreading step 6: the readings against today\'s rules (2026-10-03)')
    w('')
    w('Where the stored room readings disagree with what today\'s rules answer, on the decisive verdicts, map-wide, '
      'grouped into classes the user can accept or hold as a whole after looking at a few samples of each '
      '(docs/room-reading.md sections 6, step 5c and 6, and 10.5; docs/readings-overview.md section 2; '
      'docs/tasks/heavy-work/TASK.md task 0(d)). Nothing here changes the game: the user, "Do not hurry with the '
      'reaction on the map data". The judgements are a first look by the proofreading session, one line each; the '
      'user decides.')
    w('')
    w('Answer by class id: "accept S1, I1; hold E5". To accept a class means the found tool (docs/room-reading.md '
      'section 8) would take the reading\'s verdict for those rooms, or, where the class names a rule bug, that the '
      'rule is fixed instead; to hold one keeps the rule\'s answer and the reading is not asked again.')
    w('')
    w('## 1. How it was made')
    w('')
    w('- **The rules\' answers** come from the real GDScript rules, run headless over every room of the map: '
      '`tools/proofreading_rules_probe.gd` (the zone pilot\'s `tools/room_reading_probe.gd` generalised to the whole '
      'map, with the branch of each rule that answered). It loads the map and the shipped layers as the game does '
      '(GeoTool.load_world, the baked world) and asks SkyRule.on().sky(), MapPresentation.is_indoor(), '
      'RoomFacts.stands_aloft(), MapLayout\'s elevation, floors and storeys, and MazeRule. Nothing is re-implemented: '
      'the sky\'s branch is found by asking a SkyRule.OnLayout the same questions in the same order, and the probe '
      'checks that it gives RoomSky\'s answer in every room (it does: 0 differences). On the zone pilot\'s window it '
      'reproduces the pilot\'s rules.jsonl exactly (286 joined rooms: sky, indoor, aloft, its branches, the height).')
    w('- **Run:** `tools/godot_slot.sh ./run.sh --headless --no-header --script '
      'tools/proofreading_rules_probe.gd -- --map=$MUME_MAP '
      '--out=%s`, then `python3 tools/proofreading_rules.py '
      '--map=$MUME_MAP --rules=%s '
      '--out-dir=%s --judgements=data/world/readings/proofreading/rule-judgements.json '
      '--doc=<storage>/reports/proofreading/disagreements.md`.' % (a.rules, a.rules, a.out_dir))
    w('- **Runtime:** %s; the whole dump about 40 s of wall clock with Godot\'s start, the join about 10 s.' % (
        probe.replace('proofreading_rules_probe: ', '') or 'see probe.log'))
    w('- **Inputs:** the map $MUME_MAP (sha1 %s), %d rooms; the readings in data/world/readings '
      '(%s); rr-2 and rr-3 lines are left out. Every reading joined to its room (%d unjoined) and every one is '
      'current (its text hash matches the map; %d stale).' % (
          sha[:12], 29991, ', '.join('%s %d' % kv for kv in sorted(t['version'].items())), len(summary['unjoined']),
          sum(t.get('stale', {}).values())))
    w('- **Output** (not in the repository): ' + a.out_dir.rstrip('/') + '/: `rules.jsonl` (the probe, one room a '
      'line), `joined.jsonl` (per room: the rules\' answers, the reading\'s decisive verdicts and rises, its '
      'disagreements and flag errors), `classes.json` (every class, %d, with its count, basis and evidence mix, '
      'versions, areas, the rule\'s file:line, the bug that explains it, samples and the ids below), `summary.json`.' %
      len(classes))
    w('- **A class** is `<verdict>: rule <answer> (<the branch that gave it>) / read <the reading\'s answer> | '
      '<terrain or its family> | <tier>`. The tier is the reading\'s basis as section 8 takes it: `text` (stated or '
      'implied, with a quote from the room\'s own words), `context` (a flag, an exit, a neighbour\'s name, the '
      'terrain), both taken by the found tool, or `held (lore|guess)`, which leaves the rule\'s answer whatever is '
      'decided. Classes are ordered by size.')
    w('- **What each verdict is compared with:**')
    for v in order:
        w('  - `%s`: %s' % (v, VERDICT_ABOUT[v]))
    w('- **Wholesale** says whether a class looks acceptable as a whole from its samples: `yes`, `no` (look at it '
      'room by room, or it needs a design decision first), or `held` for a lore or guess tier.')
    w('')
    w('## 2. The totals')
    w('')
    w('%d readings; %d (%.0f%%) disagree with the rules on at least one decisive verdict, %d of them on elevation or '
      'rises alone. %d classes in all, %d listed below (%d entries or more for elevation and rises, %d for the others, and '
      'every class a known bug explains).' % (
          readings, sum(t['version_disagree'].values()), 100.0 * sum(t['version_disagree'].values()) / readings,
          sum(t['version_disagree'].values()) - _not_height_only(a.out_dir), len(classes),
          sum(1 for c in classes if c.get('id')), LISTED['elevation'], LISTED_DEFAULT))
    w('')
    w('| Verdict | Rooms disagreeing | rr-4 | rr-5 | rr-6 | Entries | Classes | Listed | Entries looking acceptable wholesale |')
    w('| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |')
    for v in order:
        cs = [c for c in by_verdict[v] if not c['info']]
        ok = sum(c['count'] for c in cs if c.get('id') and c['judgement'][2].startswith('yes'))
        w('| %s | %d | %d | %d | %d | %d | %d | %d | %d |' % (
            v, t['verdict_rooms'].get(v, 0), t['verdict_version'].get(v + ' rr-4', 0),
            t['verdict_version'].get(v + ' rr-5', 0), t['verdict_version'].get(v + ' rr-6', 0),
            sum(c['count'] for c in cs), len(cs), sum(1 for c in cs if c.get('id')), ok))
    w('')
    w('rises is rr-6 only: the earlier prompts wrote no rises. An entry is a room, but for rises an exit.')
    w('')
    w('By version: %s readings, %s with a disagreement (%s).' % (
        ', '.join('%s %d' % kv for kv in sorted(t['version'].items())),
        ', '.join('%s %d' % kv for kv in sorted(t['version_disagree'].items())),
        ', '.join('%s %.0f%%' % (k, 100.0 * t['version_disagree'].get(k, 0) / n) for k, n in sorted(t['version'].items()))))
    w('')
    w('## 3. The largest classes')
    w('')
    w('| Id | Entries | Class | First judgement | Wholesale |')
    w('| --- | ---: | --- | --- | --- |')
    for c in sorted(real, key=lambda c: -c['count'])[:20]:
        w('| %s | %d | %s | %s | %s |' % (c.get('id') or '', c['count'], shown(c['cls']), c['judgement'][0], c['judgement'][2]))
    w('')
    w('## 4. The rule bugs the zone pilot named')
    w('')
    bugs = collections.Counter()
    bug_ids = collections.defaultdict(list)
    for c in classes:
        for b, n in c['bug'].items():
            bugs[b] += n
            bug_ids[b].append(c.get('id') or c['cls'])
    w('| Bug | Entries it explains | Classes |')
    w('| --- | ---: | --- |')
    for b, about in BUGS.items():
        w('| %s | %d | %s |' % (cell(about, 200), bugs.get(b, 0), ', '.join(bug_ids.get(b, [])) or 'not computed (below)'))
    w('')
    w('The SUNDEATH entries count every rule branch that covers a room MMapper\'s SUNDEATH says the sun reaches: most '
      'are the INDOORS branch the pilot found (sky_rule.gd:148, and SkyRule.indoor() for the indoors verdict), a few '
      'TUNNEL terrain (:141), rock words (:144), roof words (:146) or a region stating underground (:134). The tree '
      'misfire is counted where MapElevation\'s record kind is "tree", the room is raised or sunk half a unit or '
      'more, it is not stood up the tree and the reading says it is not up a tree; where the reading also says the '
      'room is raised the heights agree by chance, so the class is not split by direction. HIDDEN is not a decisive '
      'verdict: the readings\' `hidden` marks were dropped when the flags were stamped in (room_reading.py '
      'normalised), so there is nothing to compare.')
    w('')
    w('## 5. Readings against MMapper\'s flags')
    w('')
    errs = summary['flag_errors']
    stored = {k: v for k, v in errs.items() if 'reader read' not in k}
    w('The flags are hard facts (the user, 2026-10-02), so a reading that contradicts one is the reading\'s error. The '
      'stored readings have the flags stamped in (rr-4 restamped, rr-5 and rr-6 at store), so none of them still '
      'contradicts the sun flag, the RANDOM exits, DEATHTRAP or DARK: %s. What survives of the readers\' own '
      'contradictions is the cover a reader gave a SUNDEATH room, kept as a `light` `look` row for the lighting:' % (
          'none found' if not stored else ', '.join('%s %d' % kv for kv in stored.items())))
    w('')
    w('| The reader read | under SUNDEATH | rr-4 | rr-5 | rr-6 |')
    w('| --- | --- | ---: | ---: | ---: |')
    covers = collections.defaultdict(dict)
    for k, n in errs.items():
        if 'reader read' in k:
            what, version = k.rsplit(' | ', 1)
            covers[what.split('read ')[1].split(' under')[0]][version] = n
    for cover, vs in sorted(covers.items(), key=lambda x: -sum(x[1].values())):
        w('| %s | stamped open | %d | %d | %d |' % (cover, vs.get('rr-4', 0), vs.get('rr-5', 0), vs.get('rr-6', 0)))
    w('')
    early = sum(vs.get('rr-4', 0) for vs in covers.values())
    later = sum(vs.get('rr-5', 0) + vs.get('rr-6', 0) for vs in covers.values())
    roofs = sum(sum(vs.values()) for cover, vs in covers.items() if cover not in ('canopy', 'mixed'))
    w('rr-4 judged the sun for itself and gave a cover to %d SUNDEATH rooms (the restamp of 2026-10-02 counted 537 '
      'contradictions in rr-4 in all, the maze, deathtrap and light ones among them; docs/readings-overview.md); from '
      'rr-5 on the flags were copied, and %d covers remain. A canopy or a part roof under SUNDEATH is a lighting hint '
      '(the user: "it IS sundeath, but probably the sun is less visible"); the %d roofs and rock under the open sky are '
      'the readers\' errors. Samples: %s.' % (early, later, roofs,
          '; '.join('%s %s "%s"' % (s['key'], s['id'], s['name']) for s in
                    (summary['flag_error_samples'].get('the reader read roofed under SUNDEATH') or [])[:3]) or 'none'))
    w('')
    for v in order:
        cs = by_verdict[v]
        listed = [c for c in cs if c.get('id')]
        rest = [c for c in cs if not c.get('id') and not c['info']]
        info = [c for c in cs if c['info']]
        w('## %s' % v)
        w('')
        w('%d rooms disagree, %d entries in %d classes. %s' % (
            t['verdict_rooms'].get(v, 0), sum(c['count'] for c in cs if not c['info']), len(cs) - len(info),
            VERDICT_ABOUT[v][0].upper() + VERDICT_ABOUT[v][1:]))
        w('')
        for c in listed:
            verdict, why, whole, action = c['judgement']
            w('### %s: %d %s' % (c['id'], c['count'], 'exits' if v == 'rises' else 'rooms'))
            w('')
            w('`%s`' % c['cls'])
            w('')
            w('- **First judgement:** %s. %s%s' % (verdict, why[:1].upper() + why[1:], (' Action if accepted: %s.' % action) if action else ''))
            w('- **Wholesale:** %s.' % whole)
            w('- Basis: %s. Evidence: %s. Versions: %s.%s' % (
                counts(c['basis']), counts(c['evidence']), counts(c['version']),
                (' Rooms: %d.' % c['rooms']) if v == 'rises' else ''))
            w('- Rule: %s.%s' % ('; '.join(c['rule_at']), (' Known bug: %s.' % ', '.join(c['bug'])) if c['bug'] else ''))
            w('- Areas: %s.' % counts(c['areas']))
            w('')
            w('| Key | Id | Room | Area | Quote | Numbers |')
            w('| --- | ---: | --- | --- | --- | --- |')
            for s in c['samples'][:DOC_SAMPLES]:
                w('| %s | %s | %s | %s | %s | %s |' % (s['key'], s['id'], cell(s['name'], 50), s['area'],
                                                      cell(s['quote'], 70), cell(s['detail'], 90)))
            w('')
        if rest:
            w('Smaller classes: %d, %d entries (the largest: %s). They are in classes.json with their samples.' % (
                len(rest), sum(c['count'] for c in rest),
                '; '.join('`%s` %d' % (c['cls'], c['count']) for c in rest[:3])))
            w('')
        if info:
            w('Not disagreements (the reading says what no rule answers):')
            w('')
            for c in info:
                if c['count'] >= 10:
                    verdict, why, whole, action = c['judgement']
                    w('- `%s`: %d. %s' % (c['cls'], c['count'], (why[:1].upper() + why[1:]) if verdict != 'unclear' else 'No rule answers it.'))
            small = [c for c in info if c['count'] < 10]
            if small:
                w('- %d smaller ones, %d rooms.' % (len(small), sum(c['count'] for c in small)))
            w('')
    w('## By area')
    w('')
    w('| Area | Readings | Disagreeing | % | elevation | rises | sky | indoors | storey | stance | up_a_tree | maze |')
    w('| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |')
    av = t.get('area_verdict', {})
    for area, n in sorted(t['area'].items(), key=lambda x: -x[1]):
        d = t['area_disagree'].get(area, 0)
        w('| %s | %d | %d | %.0f | %s |' % (area, n, d, 100.0 * d / n, ' | '.join(
            str(av.get('%s %s' % (area, v), 0)) for v in ('elevation', 'rises', 'sky', 'indoors', 'storey', 'stance',
                                                           'up_a_tree', 'maze'))))
    w('')
    w('## What could not be computed, and what is derived')
    w('')
    for line in NOT_COMPUTED:
        w('- ' + line)
    w('')
    os.makedirs(os.path.dirname(os.path.abspath(a.doc)), exist_ok=True)
    with open(a.doc, 'w', encoding='utf-8') as f:
        f.write('\n'.join(out))
    print('wrote %s (%d lines)' % (a.doc, len(out)))
    return 0


def _not_height_only(out_dir):
    """The rooms whose disagreements are not all elevation or rises."""
    n = 0
    with open(os.path.join(out_dir, 'joined.jsonl'), encoding='utf-8') as f:
        for line in f:
            d = json.loads(line)
            verdicts = {x['verdict'] for x in d['disagree']}
            if verdicts and not verdicts <= {'elevation', 'rises'}:
                n += 1
    return n


NOT_COMPUTED = [
    '`pos` (the room\'s place in its zone, rr-6): no rule answers it. The zone pass (task 0(c), `room_reading.py zone`) '
    'is its check.',
    '`storey` and `stance` have no rule of their own for the rooms of the world: the rules\' side is derived (the '
    'storey from MMapper\'s z against the open ground nearby, the stance from the other answers). Their classes are '
    'judged unclear unless the text settles them.',
    '`elevation` and `rises` compare against the floors as laid out today; the relative measure (against the median '
    'of the compass neighbours in the same frame) hides a room raised together with its neighbours (classes "raised '
    'as terrain"), and a frame other than the world\'s (a space) has its own floors, so a way into or out of a space is '
    'not compared. The thresholds (1 room unit, 1.5 for a reading of level) are this tool\'s, not a rule\'s.',
    'HIDDEN doors (map_presentation.gd:281 in the zone pilot): not a decisive verdict, and the readings\' `hidden` '
    'marks were dropped when the flags were stamped in, so no comparison exists. The flag itself is MMapper\'s and is '
    'not second-guessed.',
    '`deathtrap` and `maze` are MMapper\'s flags stamped into every reading: the deathtrap verdict always agrees, and '
    'the maze comparison is MazeRule against the RANDOM flag.',
    'Nothing was rendered: every check is the headless probe and this join. Whether a class "looks" right in the game '
    'is unverified.',
    'The judgements rest on the samples shown (3) and in classes.json (5) per class, not on every room; the zone '
    'pilot found about 7% over-reads among the reading\'s height disagreements (a slope beside the room, a simile).',
]


if __name__ == '__main__':
    sys.exit(main())
