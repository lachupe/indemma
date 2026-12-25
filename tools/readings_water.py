#!/usr/bin/env python3
"""The readings' water current as each room's base pace, a generated overlay layer (TODO Y.9,
docs/readings-proposals/the-rest.md rank 5, step 1).

Writes data/overlays/readings_water.json: a per-room `water_pace` ({"pace", "origin": "reading", "evidence"}) that
WaterFlow.solve() takes as the room's base pace in place of its terrain's (WaterFlow.PACE: RAPIDS 1.8, WATER 1.0,
SHALLOW 0.55, UNDERWATER 0.45). The spread and the agreement still slow it there, and the direction stays what solve()
works out: MMapper's FLOW exits are hard facts, and no reading turns or reverses one.

  - Only a quoted row (`stated`, `implied`) of `water.current` sets a pace: still 0.15, slow 0.6, fast 1.4, torrent 2.0
    (READ). A `context` row only nudges the terrain's pace a quarter of the way (NUDGE) and spreads to no neighbour;
    guess and lore rows are dropped.
  - The words only move the water the way they say: fast and torrent never slow a room (RAPIDS read `fast` keeps its
    1.8), still and slow never speed one up (SHALLOW read `slow` keeps its 0.55).
  - A room MUME carries a swimmer through (a FLOW exit out of it or into it) runs at least slow (FLOW_FLOOR), whatever
    its words say: a pond the mappers flagged FLOW is not still.
  - Smoothed along the water so that it does not jump room to room: a read room takes in its read neighbours a little
    (OWN_NEAR), and a reading spreads to the unread water up to two rooms off, fading (SPREAD), against the room's own
    terrain pace, which counts as one reading. Only through water rooms (WATER, SHALLOW, RAPIDS, UNDERWATER), joined by
    the grid's cells beside them or a compass exit.
  - A current read on a land room (a road beside a stream) is counted and not used: it must not move a land room.
  - A room whose pace a shipped hand layer already sets is left to the hand (the layers stack: readings.json and the
    user's file lie over this one).
  - Only a pace that differs from the terrain's by MIN_CHANGE or more is written.

The waterfalls (TODO Y.15, the-rest.md rank 5 item 2): a room whose quoted `water.feature` row says `waterfall` gets a
`waterfall` {"side", "partner", "role", "basis", "origin": "reading", "evidence"}: where the falling water stands, for
src/runtime/world/waterfalls.gd, which draws a sheet and a spray only where the drawn ground drops far enough there.
  - `partner` "across": the fall is on the room's `side` (west, north, east, south), between it and the room across
    (its exit that way, or the layout's room beside it); `side` "" when nothing says which: the client tries all four
    and takes the side of the largest drop to water. "down" / "up": the fall is between the room and the room its down
    or up exit leads to (stacked over or under it), at the room's `side`, which then must be known.
  - `role` "top" (the water falls out of this room), "foot" (it falls into it) or "" (the drawn ground decides): from
    the room's name ("Top of the Falls", "Below a Waterfall"), then the quote ("from above", "over the edge").
  - In this order: a compass word in the quote ("the waterfall to the south", "cascading eastwards"); a fall between
    storeys (a top with a down exit, a foot with an up one); a FLOW exit out of a top (or of a room that says neither)
    or into a foot; else "" across. A fall between storeys takes the side across from the room's one way along the
    water (FLOW first): the water comes from there, or leaves that way, and falls on the other side.
  - A quote that only hears the water ("the roar of a waterfall can be heard") places nothing; a hand layer's
    `waterfall` wins. A room whose quoted `water.kind` is dry or frozen ("dry riverbed") has no falling water.

The dry rooms (FIX.1347): data/world/readings/water_dry.json lists the rooms of water whose own words say dry ground, each with its quote.
  Each gets a `water_dry` {"ground": "land" | "bed", "origin": "reading", "evidence"} and no `water_pace`; a quote the room's words do not
  hold, a room the map lacks and a room that is no water stop the tool. A hand layer's `water_dry` wins ("water" takes a reading back).

  python3 tools/readings_water.py [--map=$MUME_MAP] [--out=data/overlays/readings_water.json]
      [--dry-rooms-only] [--report=<file.json>] [--dry-run]
"""
import argparse
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.shared import dry_ground  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import vocab  # noqa: E402

DRY = os.path.join(rr.ROOT, 'data', 'world', 'readings', 'water_dry.json')
LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_water.json')
PACE = {'RAPIDS': 1.8, 'WATER': 1.0, 'SHALLOW': 0.55, 'UNDERWATER': 0.45}
READ = {'still': 0.15, 'slow': 0.6, 'fast': 1.4, 'torrent': 2.0}
FASTER = ('fast', 'torrent')
QUOTED = ('stated', 'implied')
NUDGE = 0.25
FLOW_FLOOR = READ['slow']
# A read room's read neighbours count this much against its own reading.
OWN_NEAR = 0.35
# An unread room: its terrain's pace counts 1, a reading one room off SPREAD[1], two rooms off SPREAD[2].
SPREAD = {1: 0.5, 2: 0.2}
MIN_CHANGE = 0.05
# MMapper's grid: north is +y, east is +x.
STEP = {'n': (0, 1), 's': (0, -1), 'e': (1, 0), 'w': (-1, 0)}
SIDE = vocab.names(4)
ACROSS = vocab.opposite(4, as_letters=True)
# The waterfalls (Y.15): whether a room is the fall's top or its foot, by its name, then by the quote.
TOP_NAME = re.compile(r'\b(top|above|atop|brink|edge|lip|head)\b', re.I)
FOOT_NAME = re.compile(r'\b(bottom|below|beneath|base|foot|under|basin)\b', re.I)
TOP_QUOTE = re.compile(r'over the (edge|lip|brink|cliff|ledge)|off the top|top of|hurls itself over|at the edge of', re.I)
FOOT_QUOTE = re.compile(r'from above|right above|overhead|from the (heights|ceiling|roof)|bottom of|base of|foot of|'
                        r'from unseen heights|down from above|crashing down from|beneath the|below the', re.I)
COMPASS = re.compile(r'\b(north|south|east|west)(ward|wards|ern)?\b', re.I)
HEARD = re.compile(r'\b(hear|heard|sound|noise)\b', re.I)


def water_near(mm):
    """Room -> the water rooms beside it: the grid's four cells on its level, and its compass exits either way."""
    water = {i for i, r in mm.items() if r.get('terrain') in PACE}
    at = collections.defaultdict(list)
    for i in water:
        at[tuple(mm[i]['at'])].append(i)
    near = {i: set() for i in water}
    for i in water:
        x, y, z = mm[i]['at']
        for d, (dx, dy) in STEP.items():
            near[i].update(j for j in at.get((x + dx, y + dy, z), ()) if j != i)
            for j in mm[i]['exs'].get(d, ()):
                if j in water and j != i:
                    near[i].add(j)
                    near[j].add(i)
    return near


def flowing(mm):
    """The rooms a FLOW exit leaves or enters."""
    out = set()
    for i, r in mm.items():
        for d, flags in r.get('xf', {}).items():
            if 'FLOW' in flags:
                out.add(i)
                out.update(t for t in r['exs'].get(d, ()) if t in mm)
    return out


def currents(reading):
    """The reading's `water.current` rows as (value, basis, quote), values on READ only (rr.features_of(): rr-3's flat
    rows and rr-2's groups alike)."""
    rows = []
    for path, value, basis, ev in rr.features_of(reading):
        if path == 'features.water.current' and str(value) in READ:
            rows.append((str(value), str(basis), ([e for e in ev if isinstance(e, str)] or [''])[0]))
    return rows


def features(reading, name):
    return [v for path, v, basis, _ in rr.features_of(reading)
            if path == 'features.water.feature' and str(v) == name and basis in QUOTED]


def fall_quotes(reading):
    """The quotes of the reading's quoted `waterfall` rows, as (basis, quote)."""
    return [(str(basis), ' '.join(e for e in ev if isinstance(e, str)))
            for path, v, basis, ev in rr.features_of(reading)
            if path == 'features.water.feature' and str(v) == 'waterfall' and basis in QUOTED]


def dry_water(reading):
    """True where a quoted row says the water is gone: a `water.kind` of "dry riverbed" or "frozen stream", or `water.wet` false."""
    return any(basis in QUOTED and ((path == 'features.water.kind' and re.match(r'\s*(dry|frozen)\b', str(v), re.I))
                                    or (path == 'features.water.wet' and v is False))
               for path, v, basis, _ in rr.features_of(reading))


def fall_role(name, quote):
    """"top", "foot" or "": the room's name first, then the quote."""
    top, foot = bool(TOP_NAME.search(name)), bool(FOOT_NAME.search(name))
    if top != foot:
        return 'top' if top else 'foot'
    top, foot = bool(TOP_QUOTE.search(quote)), bool(FOOT_QUOTE.search(quote))
    if top != foot:
        return 'top' if top else 'foot'
    return ''


def water_ways(mm, i):
    """The room's compass exits along the water, as {direction: flows}, flows "out", "in" or "": FLOW out of it, FLOW
    into it from the room across, or a plain exit to a room of water."""
    r = mm[i]
    ways = {}
    for d in STEP:
        for t in r['exs'].get(d, ()):
            if t not in mm or t == i:
                continue
            if 'FLOW' in r['xf'].get(d, ()):
                ways[d] = 'out'
            elif any(i in mm[t]['exs'].get(e, ()) and 'FLOW' in mm[t]['xf'].get(e, ()) for e in STEP):
                ways.setdefault(d, 'in')
            elif mm[t].get('terrain') in PACE:
                ways.setdefault(d, '')
    return ways


def vertical_side(ways):
    """The side a fall between storeys hangs at: across from the room's one way along the water (FLOW first)."""
    flowing_ways = [d for d, f in ways.items() if f]
    pick = flowing_ways if len(flowing_ways) == 1 else list(ways) if len(ways) == 1 else []
    return SIDE[ACROSS[pick[0]]] if pick else ''


def waterfall(mm, i, quotes):
    """The room's `waterfall` entry and the census row that says how it was placed, or (None, why not)."""
    seen = [(b, q) for b, q in quotes if not HEARD.search(q)]
    if not seen:
        return None, 'only heard ("the roar of a waterfall can be heard"): not placed'
    best = [r for r in seen if r[0] == 'stated'] or seen
    quote = ' '.join(q for _, q in best)
    r = mm[i]
    role = fall_role(r['name'], quote)
    ways = water_ways(mm, i)
    evidence = 'reading (tools/readings_water.py, Y.15): %s' % '; '.join('waterfall (%s) "%s"' % e for e in best)
    entry = {'side': '', 'partner': 'across', 'role': role, 'origin': 'reading', 'evidence': evidence}
    named = {m.group(1).lower()[0] for m in COMPASS.finditer(quote)}
    down = bool(r['exs'].get('d')) and any(t in mm for t in r['exs']['d'])
    up = bool(r['exs'].get('u')) and any(t in mm for t in r['exs']['u'])
    if len(named) == 1:
        entry['side'] = SIDE[named.pop()]
        entry['basis'] = 'words'
    elif (role == 'top' and down) or (role == 'foot' and up):
        entry['partner'] = 'down' if role == 'top' else 'up'
        entry['side'] = vertical_side(ways)
        entry['basis'] = 'storeys'
        if not entry['side']:
            return None, 'a fall between storeys with no side to hang it at: not placed'
    else:
        out = [d for d, f in ways.items() if f == 'out']
        into = [d for d, f in ways.items() if f == 'in']
        pick = into if role == 'foot' else out
        if len(pick) == 1:
            entry['side'] = SIDE[pick[0]]
            entry['basis'] = 'flow'
        else:
            entry['basis'] = 'drop'
    return entry, 'placed by %s (%s)' % (entry['basis'], entry['partner'])


def directed(value, base):
    """The read pace, moved only the way the words say from the terrain's."""
    pace = READ[value]
    return max(pace, base) if value in FASTER else min(pace, base)


def hand_paces(paths, field='water_pace'):
    """Overlay key -> layer file, for the shipped hand layers' rooms that set `field`."""
    out = {}
    for path in paths:
        if not os.path.exists(path):
            continue
        rooms = json.load(open(path, encoding='utf-8')).get('rooms', {})
        for key, entry in (rooms.items() if isinstance(rooms, dict) else ()):
            if isinstance(entry, dict) and field in entry:
                out[key] = os.path.basename(path)
    return out


def spoken(text):
    return ' '.join(str(text).split())


def dry_rooms(mm, keys, stated, hand):
    index = {k: i for i, k in keys.items()}
    out, faults = {}, []
    for key, row in sorted(stated.items()):
        room, quote = mm.get(index.get(key)), spoken(row.get('quote', ''))
        if room is None:
            faults.append('%s: no room of this map' % key)
        elif room.get('terrain') not in dry_ground.WATERS:
            faults.append('%s: %s is no water' % (key, room.get('terrain')))
        elif row.get('ground') not in dry_ground.DRY:
            faults.append('%s: ground %r is none of %s' % (key, row.get('ground'), ', '.join(dry_ground.DRY)))
        elif not quote or quote not in spoken('%s. %s' % (room.get('name', ''), room.get('desc', ''))):
            faults.append('%s: its words do not say %r' % (key, quote))
        elif key not in hand:
            out[key] = {'ground': row['ground'], 'origin': 'reading', 'evidence': 'reading (tools/readings_water.py, FIX.1347): "%s"' % quote}
    if faults:
        raise ValueError('water_dry.json: %s' % '; '.join(faults))
    return out


def lay_dry(rooms, dry):
    kept = {key: {field: value for field, value in entry.items() if field != dry_ground.FIELD} for key, entry in rooms.items()}
    out = {key: entry for key, entry in kept.items() if entry}
    for key, value in dry.items():
        entry = out.setdefault(key, {})
        entry.pop('water_pace', None)
        entry[dry_ground.FIELD] = value
    return out


def plan(mm, keys, readings, hand, hand_falls=None):
    """The layer's rooms and the report. `keys`: room id -> overlay key; `readings`: overlay key -> stored reading;
    `hand`: hand_paces(); `hand_falls`: hand_paces(..., 'waterfall')."""
    hand_falls = hand_falls or {}
    index = {k: i for i, k in keys.items()}
    near = water_near(mm)
    flow = flowing(mm)
    census, values = collections.Counter(), collections.Counter()
    read, nudged, evidence = {}, {}, {}
    falls = set()
    for key in sorted(readings):
        i = index.get(key)
        if i is None:
            continue
        if features(readings[key], 'waterfall'):
            falls.add(i)
        rows = currents(readings[key])
        if not rows:
            continue
        if i not in near:
            census['a current read on land (a stream beside it): not used'] += 1
            continue
        quoted = [r for r in rows if r[1] in QUOTED]
        base = PACE[mm[i]['terrain']]
        if quoted:
            # Stated over implied, then the mean of what is left.
            best = [r for r in quoted if r[1] == 'stated'] or quoted
            read[i] = sum(directed(r[0], base) for r in best) / len(best)
            values[best[0][0]] += 1
            evidence[i] = '; '.join('%s (%s) "%s"' % r for r in best)
        elif any(r[1] == 'context' for r in rows):
            r = [r for r in rows if r[1] == 'context'][0]
            nudged[i] = base + (directed(r[0], base) - base) * NUDGE
            evidence[i] = '%s (context, a nudge) "%s"' % (r[0], r[2])
        else:
            census['not quoted (guess, lore): dropped'] += 1
    # Smoothed: a read room with its read neighbours; an unread one from the readings up to two rooms off.
    pace = {}
    for i, own in read.items():
        total, weight = own, 1.0
        for j in near[i]:
            if j in read:
                total += read[j] * OWN_NEAR
                weight += OWN_NEAR
        pace[i] = total / weight
    spread_from = {}
    for i in near:
        if i in read or i in nudged:
            continue
        total, weight, ring, seen, origin = PACE[mm[i]['terrain']], 1.0, {i}, {i}, []
        for step in (1, 2):
            ring = {j for k in ring for j in near[k]} - seen
            seen |= ring
            for j in ring:
                if j in read:
                    total += read[j] * SPREAD[step]
                    weight += SPREAD[step]
                    origin.append(j)
        if origin:
            pace[i] = total / weight
            spread_from[i] = origin
    pace.update(nudged)
    rooms = {}
    for i in sorted(pace):
        base = PACE[mm[i]['terrain']]
        value = pace[i]
        if i in flow and value < min(base, FLOW_FLOOR):
            value = min(base, FLOW_FLOOR)
            census['a FLOW room read slower than slow: kept at slow'] += 1
        key = keys.get(i)
        if key is None:
            continue
        if key in hand:
            census['a hand layer sets the pace: the hand wins'] += 1
            continue
        if abs(value - base) < MIN_CHANGE:
            census['about the terrain\'s pace: not written'] += 1
            continue
        if i in evidence:
            why = evidence[i]
        else:
            why = 'spread along the water from %s' % ', '.join(sorted(keys.get(j, str(j)) for j in spread_from[i])[:4])
        rooms[key] = {'water_pace': {'pace': round(value, 2), 'origin': 'reading',
                                     'evidence': 'reading (tools/readings_water.py, Y.9): %s' % why}}
        census['written, ' + ('faster' if value > base else 'slower')
               + (' (read)' if i in read else ' (context)' if i in nudged else ' (spread)')] += 1
    # The waterfall rooms, by place: joined through any exit or the water.
    places, seen = 0, set()
    links = rr.neighbours(mm)
    for i in falls:
        if i in seen:
            continue
        places += 1
        todo = [i]
        seen.add(i)
        while todo:
            k = todo.pop()
            for j in set(links.get(k, ())) | near.get(k, set()):
                if j in falls and j not in seen:
                    seen.add(j)
                    todo.append(j)
    # The waterfalls (Y.15).
    falls_census = collections.Counter()
    fall_places = collections.Counter()
    for i in sorted(falls):
        key = keys.get(i)
        if key is None:
            continue
        if key in hand_falls:
            falls_census['a hand layer sets the waterfall: the hand wins'] += 1
            continue
        if dry_water(readings[key]):
            falls_census['its water is dry or frozen by the reading: no falling water'] += 1
            continue
        entry, why = waterfall(mm, i, fall_quotes(readings[key]))
        falls_census[why] += 1
        if entry is None:
            continue
        rooms.setdefault(key, {})['waterfall'] = entry
        fall_places[entry['partner'] + (' ' + entry['side'] if entry['side'] else ' (any side)')] += 1
    report = {
        'rooms written': len(rooms),
        'rows': dict(sorted(census.items())),
        'quoted currents on water used, by value': dict(values.most_common()),
        'waterfalls (Y.15)': {'rooms read': len(falls), 'places': places,
                              'rooms written': sum(1 for e in rooms.values() if 'waterfall' in e),
                              'rows': dict(sorted(falls_census.items())), 'where': dict(fall_places.most_common())},
    }
    return rooms, report


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_water.py (TODO Y.9, docs/readings-proposals/the-rest.md rank 5) from the stored '
            "room readings' `water.current` rows: each room's base pace for WaterFlow.solve(), in place of its terrain's. "
            'A SHIPPED layer (MapOverlay.DEFAULTS) under readings.json and every hand layer, so a hand `water_pace` wins. '
            'Never edit by hand: run the tool again; put a correction in readings.json.',
            'Quoted rows only (still 0.15, slow 0.6, fast 1.4, torrent 2.0, never against the terrain\'s way), smoothed '
            'along the water. The direction is never the reading\'s: FLOW exits and solve() decide it.',
            'Waterfalls (TODO Y.15): per room whose quoted `water.feature` says waterfall a `waterfall` {side, partner, '
            'role, basis}: where its sheet and spray stand; src/runtime/world/waterfalls.gd draws them only over a drawn drop.',
            'Dry rooms (FIX.1347): `water_dry` {ground land or bed} of data/world/readings/water_dry.json; the room is laid as land, never water.',
            'Rooms: %d.' % report['rooms written'],
        ],
        rooms=rooms,
    )


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--dry', default=DRY, help='the rooms read as dry (water_dry.json)')
    ap.add_argument('--dry-rooms-only', action='store_true', help='lay the dry rooms into the layer as it stands; paces and falls stay')
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--report', default='', help='also write the report to this JSON file')
    ap.add_argument('--dry-run', action='store_true', help='print the report only')
    a = ap.parse_args()
    mm = rr.load(a.map)
    keys, _ = rr.by_key(mm)
    overlays = os.path.join(rr.ROOT, 'data', 'overlays')
    layers = [path for path in (os.path.join(overlays, n) for n in sorted(os.listdir(overlays))) if path.endswith('.json') and path != LAYER]
    with open(a.dry, encoding='utf-8') as handle:
        dry = dry_rooms(mm, keys, json.load(handle)['rooms'], hand_paces(layers, dry_ground.FIELD))
    if a.dry_rooms_only:
        with open(LAYER, encoding='utf-8') as handle:
            document = json.load(handle)
        document['rooms'] = lay_dry(document['rooms'], dry)
        with open(a.out, 'w', encoding='utf-8') as handle:
            handle.write(json.dumps(document, ensure_ascii=False, indent=1) + '\n')
        print('wrote', a.out, '(%d rooms, %d of them dry)' % (len(document['rooms']), len(dry)))
        return
    rooms, report = plan(mm, keys, rr.stored_readings([a.readings]), hand_paces(layers), hand_paces(layers, 'waterfall'))
    rooms = lay_dry(rooms, dry)
    report.update({'rooms written': len(rooms), 'stated dry (FIX.1347)': {key: value['ground'] for key, value in dry.items()}})
    print(json.dumps(report, ensure_ascii=False, indent=1))
    if a.report:
        with open(a.report, 'w', encoding='utf-8') as f:
            json.dump(report, f, ensure_ascii=False, indent=1)
    if a.dry_run:
        return
    overlay_layer.write_layer(a.out, layer(rooms, report))
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
