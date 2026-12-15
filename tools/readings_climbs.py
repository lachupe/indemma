#!/usr/bin/env python3
"""The room readings' ways up and down in the open as ledges: a generated overlay layer (TODO FIX.125, P4; the user,
2026-10-09: "YES. DO THAT. we already have tooling to apply it. So just apply it", of the readings' heights, Y.1).

Writes data/overlays/readings_climbs.json: for every way up or down between two rooms under the open sky, one `climb`
on the LOWER room (docs/current/ground-and-ways.md, "Spaces: raised rooms and mild miniatures"), in the format of data/overlays/relief_climbs.json, so that
MapElevation's Solver (read_climbs()) takes the pair as a ledge: the upper room stands `rise` over the lower, the side
they share a face the way climbs. A climb pair is found whatever the land's bake took of it (find_pairs(): "consumed"
is bypassed) and is a pair of its own outside a town's "built" class.

A pair is written where:
  - MMapper lays the two side by side on its grid: one cell east, west, north or south, the same z (the relief
    layer's rule, tools/relief_read.py climb_layer()); and no exit along the ground joins them (the ledge is not drawn
    then: MapElevation.ledge_shape());
  - the lower room's way up is its only one and leads to the upper, the upper has no way up back (orient()), and
    neither end is RANDOM, SPECIAL or NO_EXIT;
  - both rooms are outdoors: no INDOORS, TUNNEL, CAVERN, UNDERWATER, no water (WATER, SHALLOW, RAPIDS), no town (CITY:
    a built way, a wall's or a tower's stair, is the town's), no deathtrap;
  - both readings are current (the room's words unchanged since) and put the room under the open sky (`open`, or a
    forest's `canopy`), not indoors, not up a tree, not on a storey of a building (`storey` other than 0 or `landform`
    "built", stated or implied); a sky, environment or up_a_tree a shipped layer states wins over the reading's;
  - neither end is a way of its own kind (a ladder, a rope, a hole, a trapdoor, a tree...; WayShape.CLIMBED, the
    readings' words for them): those are RoomWays' climbed ways, drawn in the room, not ledges;
  - no hand or reading layer over it gives the lower room a `climb` (layout_hand.json, readings.json: theirs stand) or
    sets the kind of either end's way (`ways`). The seeds under it (pandora_seed.json, relief_climbs.json) do not count.

`rise`: the largest grade the two readings give the way (the lower room's `up` row, the upper room's `down` row;
GRADE_UNITS of bake/facts/terrain_facts.py: + 1.5, ++ 4.6), whatever the basis (an exit up is a fact; the amount soft, as
Y.1 has it), RISE_LEAST at the least. `kind`: what the way is, only where a reading says it with a quote (stated or
implied), stairs and steps as "stairs", a path, trail, climb or scramble as "path", a slope or ramp as "bank"; else
none, and GroundWays.choose() derives it. `origin` "reading" (OverlaySchema.LINE_ORIGINS), `evidence` the grade
and the kind with their basis and quote.

A SHIPPED layer (MapOverlay.DEFAULTS), over the seeds (pandora_seed.json, relief_climbs.json) and under readings.json
and layout_hand.json, so a reading wins over a seed and a hand wins over all. Never edit by hand: run the tool again; a veto is `"climb": null` in a hand layer.

  python3 tools/readings_climbs.py [--map=<map.conf's>] [--out=data/overlays/readings_climbs.json]
      [--report=<file.json>] [--dry-run] [--show=7027,6464]
"""
import argparse
import collections
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import exit_rule  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
from bake.shared import vocab  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_climbs.json')
OVERLAYS = os.path.join(rr.ROOT, 'data', 'overlays')
# The shipped layers in MapOverlay.DEFAULTS' order (later wins) that may state a room's sky, its climb or its ways.
# (pandora.json, readings_ways.json and pandora_surface.json: retired into layout_hand.json 2026-10-24, FEAT.109; its
# Pandora lines moved to pandora_seed.json 2026-11-02, a seed under this layer, as relief_climbs.json is.)
SHIPPED = ('readings_skies.json', 'readings_places.json', 'readings.json', 'layout_hand.json', 'readings_places_over.json')
NOTE = 'reading (tools/readings_climbs.py, FIX.125)'

GRADE_UNITS = {'++': 4.6, '+': 1.5, '=': 0.0, '-': -1.5, '--': -4.6}   # bake/facts/terrain_facts.py
RISE_LEAST = 1.5
QUOTED = ('stated', 'implied')
STEP = {'n': (0, 1), 's': (0, -1), 'e': (1, 0), 'w': (-1, 0)}
ENCLOSED = set(rr.ENCLOSED)
WATER = set(vocab.terrain('water_and_under'))
TOWN = {'CITY'}
OPEN_SKIES = ('open', 'canopy')
SPECIAL = {'RANDOM', 'SPECIAL'}   # and no exit at all (exit_rule.is_exit())
# The readings' kinds of way and what a ledge is drawn as (OverlaySchema.CLIMB_KINDS).
KINDS = {'stairs': 'stairs', 'steps': 'stairs', 'path': 'path', 'trail': 'path', 'climb': 'path', 'scramble': 'path',
         'slope': 'bank', 'ramp': 'bank'}
# The readings' kinds of way that are not a ledge: WayShape.CLIMBED (a ladder, a rope, a hole, a trapdoor, a tree) and
# the ways through something (a door, a shaft, water).
NOT_A_LEDGE = {'ladder', 'rope', 'rope_ladder', 'trapdoor', 'hatch', 'hole', 'shaft', 'chimney', 'tree_climb',
               'branch', 'root', 'swim', 'dive', 'wade', 'door', 'hidden_door', 'secret_door', 'doorway', 'grate',
               'tunnel', 'passage', 'corridor', 'cave', 'crawl', 'crack', 'crevice', 'chute'}


def verdict(reading, name):
    v = (reading.get('verdicts') or {}).get(name)
    return v if isinstance(v, list) and v else None


def way_kind(reading, direction):
    """[kind, basis, quote] of the reading's way out by `direction`, or None."""
    kind = ((reading.get('exits') or {}).get(direction) or {}).get('kind')
    return kind if isinstance(kind, list) and kind else None


def grades(reading, direction, sign):
    """The reading's rows of the way by `direction` whose grade goes the way's way (`sign` +1 up, -1 down):
    [(units, grade, basis, quote)], and how many say otherwise (level or the other way)."""
    rows, against = [], 0
    for row in reading.get('rises') or []:
        if not isinstance(row, list) or len(row) < 3 or row[0] != direction or row[1] not in GRADE_UNITS:
            continue
        units = GRADE_UNITS[row[1]] * sign
        if units > 0:
            rows.append((units, row[1], row[2], row[3] if len(row) > 3 else ''))
        else:
            against += 1
    return rows, against


def stated(layers):
    """{key: {field: value}} of what the shipped layers state of a room's sky, its climb and its ways, later layers
    winning field by field, and {key: layer} of where a climb comes from."""
    out, climbs = {}, {}
    for name, data in layers:
        for key, entry in (data.get('rooms') or {}).items():
            if not isinstance(entry, dict):
                continue
            for field in ('sky', 'environment', 'up_a_tree', 'climb', 'ways'):
                if field in entry:
                    out.setdefault(key, {})[field] = entry[field]
                    if field == 'climb':
                        climbs[key] = name
    return out, climbs


def pairs_of(mm):
    """Every (lower, upper) a way up or down joins, once."""
    found = set()
    for i, room in mm.items():
        for t in room['exs'].get('u', []):
            if t != i:
                found.add((i, t))
        for t in room['exs'].get('d', []):
            if t != i:
                found.add((t, i))
    return sorted(found)


def outdoor_reason(mm, keys, readings, said, i, current):
    """Why room `i` is no end of a ledge in the open, or ''."""
    room = mm[i]
    if room['terrain'] in WATER:
        return 'water'
    if room['terrain'] in ENCLOSED:
        return 'indoors or underground by its terrain (%s)' % room['terrain']
    if room['terrain'] in TOWN:
        return 'a town (CITY): a built way, the town\'s'
    if rr.deathtrap(room):
        return 'a deathtrap'
    key = keys.get(i)
    reading = readings.get(key)
    if reading is None:
        return 'no reading'
    if not current(i, reading):
        return 'reading not current'
    hand = said.get(key, {})
    sky = hand.get('sky') or (verdict(reading, 'sky') or [None])[0]
    if hand.get('environment') == 'interior' or (verdict(reading, 'indoors') or [False])[0] is True:
        return 'indoors'
    if sky not in OPEN_SKIES:
        return 'not under the open sky'
    if hand.get('up_a_tree', (verdict(reading, 'up_a_tree') or [False])[0]) is True:
        return 'up a tree'
    storey = verdict(reading, 'storey')
    if storey and storey[0] not in (0, None) and len(storey) > 1 and storey[1] in QUOTED:
        return 'a storey of a building'
    landform = verdict(reading, 'landform')
    if landform and landform[0] == 'built' and len(landform) > 1 and landform[1] in QUOTED:
        return 'built'
    return ''


def plan(mm, keys, readings, said, climbs, current=None):
    """(rooms, report): the layer's rooms by overlay key and the count of every pair left out by why."""
    if current is None:
        current = lambda i, reading: reading.get('text_hash') == rr.text_hash(mm, i)  # noqa: E731
    count = collections.Counter()
    kinds = collections.Counter()
    rises = collections.Counter()
    rooms = {}
    for lower, upper in pairs_of(mm):
        a, b = mm.get(lower), mm.get(upper)
        if a is None or b is None:
            count['a room this map has not'] += 1
            continue
        ends = a['xf'].get('u', set()) | b['xf'].get('d', set())
        if SPECIAL & ends or not exit_rule.is_exit(a['xf'].get('u', set())) or not exit_rule.is_exit(b['xf'].get('d', set())):
            count['a special exit (RANDOM, SPECIAL, NO_EXIT)'] += 1
            continue
        if lower in b['exs'].get('u', []) or upper in a['exs'].get('d', []):
            count['ways up both ways between the two'] += 1
            continue
        if a['exs'].get('u', []) != [upper]:
            count['the lower room has another way up (or none of its own)'] += 1
            continue
        if a['at'][2] != b['at'][2]:
            count['not on one level of the grid'] += 1
            continue
        dx, dy = b['at'][0] - a['at'][0], b['at'][1] - a['at'][1]
        if abs(dx) + abs(dy) != 1:
            count['not side by side on the grid'] += 1
            continue
        if any(upper in a['exs'].get(letter, []) or lower in b['exs'].get(letter, []) for letter in STEP):
            count['joined along the ground as well'] += 1
            continue
        why = outdoor_reason(mm, keys, readings, said, lower, current) or outdoor_reason(mm, keys, readings, said, upper, current)
        if why:
            count[why] += 1
            continue
        lkey, ukey = keys[lower], keys[upper]
        low, high = readings[lkey], readings[ukey]
        ends = [(way_kind(low, 'up'), lkey), (way_kind(high, 'down'), ukey)]
        odd = [k[0] for k, _ in ends if k and k[0] in NOT_A_LEDGE]
        if odd:
            count['a way of its own kind (%s), not a ledge' % odd[0]] += 1
            continue
        if lkey in climbs:
            count['a climb of %s already' % climbs[lkey]] += 1
            continue
        if 'up' in (said.get(lkey, {}).get('ways') or {}) or 'down' in (said.get(ukey, {}).get('ways') or {}):
            count['a shipped layer sets the way\'s kind'] += 1
            continue
        up_rows, up_against = grades(low, 'up', 1)
        down_rows, down_against = grades(high, 'down', -1)
        rows = sorted(up_rows + down_rows, key=lambda r: (-r[0], rr.BASES.index(r[2]) if r[2] in rr.BASES else 9))
        rise = max(RISE_LEAST, rows[0][0]) if rows else RISE_LEAST
        if up_against or down_against:
            count['written, a reading grades it level or the other way (ignored)'] += 1
        rises[('++ (%.1f)' % rise if rise > GRADE_UNITS['+'] else '+ (%.1f)' % rise) if rows else 'no grade: the least (%.1f)' % rise] += 1
        line = {'rise': rise, 'origin': 'reading'}
        told = [(k, key) for k, key in ends if k and k[0] in KINDS and len(k) > 1 and k[1] in QUOTED]
        told.sort(key=lambda kk: QUOTED.index(kk[0][1]))
        parts = ['%s up to %s' % (a['name'], b['name'])]
        if rows:
            parts.append('grade %s %s "%s"' % (rows[0][1], rows[0][2], rows[0][3]))
        else:
            parts.append('no grade: %.1f' % RISE_LEAST)
        if told:
            kind = told[0][0]
            line['kind'] = KINDS[kind[0]]
            parts.append('%s %s "%s"' % (kind[0], kind[1], kind[2] if len(kind) > 2 else ''))
        kinds[line.get('kind', '(none: the client chooses)')] += 1
        line['evidence'] = '%s: %s' % (NOTE, '; '.join(parts))
        rooms[lkey] = {'climb': line}
    report = collections.OrderedDict()
    report['written'] = len(rooms)
    report['kinds'] = dict(sorted(kinds.items()))
    report['rises'] = dict(sorted(rises.items()))
    report['left out'] = dict(sorted(count.items(), key=lambda kv: (-kv[1], kv[0])))
    return rooms, report


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_climbs.py (TODO FIX.125, P4) from the room readings\' ways up and down in the '
            'open: one `climb` on the lower room of a pair side by side on the grid (docs/ledge-design.md), `origin` '
            '"reading", `evidence` the grade and the kind with the reader\'s quote. A SHIPPED layer (MapOverlay.DEFAULTS) '
            'over the seeds (pandora_seed.json, relief_climbs.json) and under readings.json and layout_hand.json, so a '
            'reading wins over a seed and a hand wins over all. Never edit by hand: run the tool again; veto a line with `"climb": null` in a hand layer.',
            'Pairs written: %d (kinds: %s). Left out: %s.' % (
                report['written'], ', '.join('%s %d' % kv for kv in report['kinds'].items()),
                '; '.join('%d %s' % (n, why) for why, n in report['left out'].items())),
        ],
        rooms={key: rooms[key] for key in sorted(rooms)},
    )


def shipped_layers(folder=OVERLAYS):
    out = []
    for name in SHIPPED:
        path = os.path.join(folder, name)
        if os.path.exists(path):
            with open(path, encoding='utf-8') as handle:
                out.append((name, json.load(handle)))
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=None, help="the MMapper XML map (default: map.conf's, as tools/world_bake.py finds it)")
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--report', default='', help='also write the report to this JSON file')
    ap.add_argument('--dry-run', action='store_true', help='print the report only')
    ap.add_argument('--show', default='', help='XML ids (comma-separated) whose line, or its absence, to print')
    a = ap.parse_args(argv)
    if not a.map:
        from bake import world_bake
        a.map = world_bake.default_map()
    mm = rr.load(a.map)
    keys, _ = rr.by_key(mm)
    readings = rr.stored_readings([a.readings])
    said, climbs = stated(shipped_layers())
    rooms, report = plan(mm, keys, readings, said, climbs)
    print(json.dumps(report, ensure_ascii=False, indent=1))
    for i in [int(s) for s in a.show.split(',') if s.strip().isdigit()]:
        key = keys.get(i)
        print('%d %s %s: %s' % (i, key, mm[i]['name'] if i in mm else '?', json.dumps(rooms.get(key), ensure_ascii=False)))
    if a.report:
        with open(a.report, 'w', encoding='utf-8') as f:
            json.dump(report, f, ensure_ascii=False, indent=1)
    if a.dry_run:
        return 0
    overlay_layer.write_layer(a.out, layer(rooms, report))
    print('wrote', a.out, '(%d rooms)' % len(rooms))
    return 0


if __name__ == '__main__':
    sys.exit(main())
