#!/usr/bin/env python3
"""The readings' misty places as a generated overlay layer, first step: data only, nothing drawn (TODO Y.11;
docs/readings-proposals/ambience.md, "Y.11, fog per place: the design").

The design (the Fable adviser, 2026-10-04): a place's mist is drawn as low ground sheets along its outline, reusing
maze_mist.gd (unshaded, each room's middle clear, wandering edges), fainter than the maze, fading at night and while
weather fog is on, and never through MapLighting's global `mist` channel (the weather's, one fog for the whole view).
This step writes the data that drawing will read; no reader exists yet, so nothing in the game changes.

From the quoted (`stated`, `implied`) rows `["ambience", "fog", {kind, density, where}, basis, quote]`:

  kind      mist and fog are written; haze (air, the weather's), smoke and steam (point sources: Y.12) and dust
            (mostly a dusty floor indoors) are not, and are counted
  density   light 0.15, thick 0.30 (of the maze sheet's opacity scale; the maze's own is 0.5); unsaid is light
  where     everywhere, ground or unsaid: "all" (the place's boundary sides); over_water: "water" (the water edges
            only); a compass side, a diagonal or "south and east": those sides; anything else (over the peaks, above,
            below, a corner): left out, counted

Places, as tools/readings_light.py joins them: the rooms with a misty row joined through their exits, or across one
room between them, within one MMapper area; the thicker density wins a place; a place of one room is dropped as noise
outdoors. Only rooms under the open sky (the map's terrain and the reading's sky, as for gloom): sheets are not drawn
under a roof or rock. Each room's `mist` carries its own evidence (the room's kind, density, basis and quote), so
another layer's note cannot hide it.

  python3 tools/readings_mist.py [--map=$MUME_MAP] [--out=data/overlays/readings_mist.json]
      [--report=<file.json>] [--dry-run]
"""
import argparse
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
import readings_light as rl  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_mist.json')
DRAWN = ('mist', 'fog')
DENSITY = {'light': 0.15, 'thick': 0.30}
QUOTED = ('stated', 'implied')
SIDES = ('north', 'east', 'south', 'west')


def sides_of(where):
    """'all', 'water', a list of compass sides, or None for a `where` the sheets cannot follow."""
    if where in (None, '', 'everywhere', 'ground'):
        return 'all'
    if where == 'over_water':
        return 'water'
    words = re.findall(r'north|east|south|west', str(where).lower())
    if words and re.fullmatch(r'(?:north|east|south|west|-|\s|and)+', str(where).lower()):
        return [s for s in SIDES if s in words]
    return None


def misty_row(reading, count):
    """(density, sides, evidence) of the room's quoted mist or fog row, or None; what is skipped is counted."""
    for row in reading.get('features') or []:
        if not (isinstance(row, list) and len(row) >= 4 and row[0] == 'ambience' and row[1] == 'fog'):
            continue
        value, basis = row[2], row[3]
        if not isinstance(value, dict) or basis not in QUOTED:
            continue
        kind = str(value.get('kind', ''))
        if kind not in DRAWN:
            count['not drawn as sheets: %s' % (kind or 'no kind')] += 1
            continue
        sides = sides_of(value.get('where'))
        if sides is None:
            count['a where the sheets cannot follow'] += 1
            continue
        density = DENSITY.get(str(value.get('density', 'light')), DENSITY['light'])
        quote = str(row[4]) if len(row) > 4 else ''
        return density, sides, '%s %s, %s "%s"' % (value.get('density') or 'light', kind, basis, quote)
    return None


def plan(mm, index, readings):
    key_of = {i: k for k, i in index.items()}
    count = collections.Counter()
    rows = {}
    for key, r in readings.items():
        i = index.get(key)
        if i is None:
            continue
        found = misty_row(r, count)
        if found is None:
            continue
        if r.get('text_hash') != rr.text_hash(mm, i):
            count['reading not current'] += 1
            continue
        if not rl.under_open_sky(mm[i], r):
            count['under a roof or rock (no sheets there)'] += 1
            continue
        rows[i] = found
    place_of, places = {}, []
    for start in sorted(rows):
        if start in place_of:
            continue
        group, queue = [], [start]
        place_of[start] = len(places)
        while queue:
            at = queue.pop()
            group.append(at)
            reach = set(rl.neighbours(mm[at]))
            for n in list(reach):
                reach.update(rl.neighbours(mm[n]) if n in mm else [])
            for n in sorted(reach):
                if n in rows and n not in place_of and mm[n].get('area') == mm[start].get('area'):
                    place_of[n] = len(places)
                    queue.append(n)
        places.append(group)
    rooms = {}
    sizes = collections.Counter()
    for number, group in enumerate(places):
        if len(group) < 2:
            count['a place of one room (noise outdoors)'] += 1
            continue
        density = max(rows[i][0] for i in group)
        sizes['thick' if density >= DENSITY['thick'] else 'light'] += 1
        for i in group:
            _, sides, evidence = rows[i]
            rooms[key_of[i]] = {'mist': {'density': density, 'sides': sides, 'origin': 'reading',
                                         'evidence': 'reading (tools/readings_mist.py, Y.11): a %s place of %d rooms; '
                                                     'this room: %s' % ('thick' if density >= 0.3 else 'light',
                                                                        len(group), evidence)}}
            count['in a place'] += 1
    report = collections.OrderedDict()
    report['counts'] = dict(sorted(count.items()))
    report['places by density'] = dict(sorted(sizes.items()))
    report['rooms written'] = len(rooms)
    return rooms, report


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_mist.py (TODO Y.11, first step: data only) from the room readings\' quoted mist '
            'and fog rows, joined into places: per room `mist` {density, sides, origin, evidence}. Nothing reads it yet '
            '(the ground sheets of docs/readings-proposals/ambience.md come next). A SHIPPED layer (MapOverlay.DEFAULTS) '
            'under readings.json and every hand layer, so a hand wins. Never edit by hand: run the tool again.',
            'Rooms written: %d.' % report['rooms written'],
        ],
        rooms=rooms,
    )


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--out', default=LAYER)
    ap.add_argument('--report', default='', help='also write the report to this JSON file')
    ap.add_argument('--dry-run', action='store_true', help='print the report only')
    a = ap.parse_args()
    mm = rr.load(a.map)
    _, index = rr.by_key(mm)
    rooms, report = plan(mm, index, rr.stored_readings([a.readings]))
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
