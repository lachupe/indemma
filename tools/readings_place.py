#!/usr/bin/env python3
"""The readings' piers, jetties, docks, landings and quays as a generated overlay layer, first step: data only
(TODO FIX.73, with FIX.69(a); the user approved: piers, jetties, docks and landings on water are drawn as plank decks
over water, quays as a stone edge with the water along one side).

From the quoted (`stated`, `implied`) rows `["place", "kind", <pier|jetty|dock|landing|quay|wharf>, basis, quote]` of
the stored readings (data/world/readings), per room a `waterfront`:

  kind         pier, jetty, dock, landing, quay (a wharf is a quay)
  deck         planks (the reading's ground: planks, boards, wood, timber), logs (the ground logs, or the words a log
               dock or a dock built from logs) or stone (flagstones, stone, rock, cobbles); unsaid or other ground:
               planks for a pier, jetty, dock or landing, stone for a quay
  ruined       true where the room's name or words say it is ruined, rotten, crumbled, decayed, collapsed, broken,
               tilted or disused (FIX.73's second step, the user: "A ruined log dock looks ruined"); the words in the
               evidence
  water_sides  the compass sides of the room's cell where the map has water (WATER, SHALLOW, RAPIDS, UNDERWATER rooms on
               MMapper's grid next to it, or the room's own water exits), and the sides with no room across them on the
               grid and no way through them (FIX.69(a)/FIX.73: the Grey Havens' gulf has no rooms, so its piers' and
               quays' water lies where the city's grid ends): where the deck reaches out or the quay's edge runs
  evidence     the basis and the quote

Left out: a quote whose sentence puts the place beside the room ("Just south of here ... the quay"), a landing whose words speak of stairs (a stair's landing, On a Landing 5615), and a landing whose ground the
reading does not give as built (planks, boards, wood, logs, timber; flagstones, cobbles, paving): a landing place on a
bank (pebbles, grass, dirt, rock) has no deck.

The drawing (MapPresentation.waterfront(), MapRoomView, MapProps): a pier, jetty, dock or landing under the sky is a deck
over water, on land or on a room of water (PropLooks.deck_look(): planks, logs or stone, ruined where `ruined`); a quay a
stone edge along its water sides, or a timber wharf where its deck is planks; a waterfront indoors or under rock a
landing inside at its water (FIX.73's second step); tools/readings_sides.py writes each water side as a sea edge. The
layer loads in MapOverlay.DEFAULTS under readings.json and every hand layer.

And per room `stands_on` (FIX.2048), from the reading's quoted stance: a built upper floor, roof or wall walk is
`building`; a tree stance with a quoted flet, tree house or platform is `tree`; a ship's room on the water is `ship`.
The side step closes such a room's open sides with an edge of what it stands on, never with a bank of the land
(battlements.roof_room()).

  python3 tools/readings_place.py [--map=$MUME_MAP] [--out=data/overlays/readings_place.json]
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
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import vocab  # noqa: E402

LAYER = os.path.join(rr.ROOT, 'data', 'overlays', 'readings_place.json')
QUOTED = ('stated', 'implied')
KINDS = {'pier': 'pier', 'jetty': 'jetty', 'dock': 'dock', 'docks': 'dock', 'landing': 'landing',
         'boat landing': 'landing', 'quay': 'quay', 'wharf': 'quay'}
PLANKS = {'planks', 'boards', 'wood', 'logs', 'timber'}
# A deck of logs (FIX.73's second step): the ground logs, or the words of a log dock or a deck built from logs.
LOGS = re.compile(r'\blog (?:dock|pier|landing|jetty)s?\b|\b(?:built|made) (?:from|of) (?:heavy |huge |great )?logs\b'
                  r'|\bthe logs lie\b', re.I)
# A waterfront in ruins (FIX.73's second step): drawn with gaps, tilted planks and pilings gone.
RUINED = re.compile(r'\b(?:ruin(?:ed|s)?|rott(?:en|ing)|crumbl(?:ed|es|ing)|decay(?:ed|ing)|collapsed|broken|tilted|'
                    r'disused)\b', re.I)
STONE = {'flagstones', 'stone', 'rock', 'cobbles', 'cobblestones', 'paving'}
BUILT = PLANKS | {'flagstones', 'cobbles', 'cobblestones', 'paving'}
STAIRS = re.compile(r'\bstair', re.I)
# A quote whose sentence puts the place beside this room ("Just south of here some ships lie docked at the quay").
ELSEWHERE = re.compile(r'\b(?:north|south|east|west)\w* of here\b|\bjust (?:north|south|east|west)\b', re.I)
RAISED = {'aloft_built': 'building', 'rooftop': 'building', 'upper_storey': 'building'}
PLATFORMS = {'flet', 'kitchen_flet', 'talan', 'tree_house', 'platform'}
WATER = set(vocab.terrain('water_and_under'))
SIDES = {'north': (0, 1), 'east': (1, 0), 'south': (0, -1), 'west': (-1, 0)}
EXIT_SIDES = vocab.names(4)


def deck_of(kind, ground, text=''):
    g = str(ground or '').lower()
    if kind != 'quay' and (g == 'logs' or LOGS.search(text or '')):
        return 'logs'
    if g in PLANKS:
        return 'planks'
    if g in STONE:
        return 'stone'
    return 'stone' if kind == 'quay' else 'planks'


def water_sides(mm, at_cell, i, ways=frozenset()):
    """The sides of room i's cell with water: a room of water across, the room's own exit into water, or nobody across
    and no way through (`ways`: (room, side) pairs a way leads through, ways_through())."""
    room = mm[i]
    x, y, z = (room.get('at') or [0, 0, 0])[:3]
    sides = set()
    for side, (dx, dy) in SIDES.items():
        n = at_cell.get((x + dx, y + dy, z))
        if n is not None and mm[n]['terrain'] in WATER:
            sides.add(side)
        elif n is None and (i, side) not in ways:
            sides.add(side)
    for d, targets in (room.get('exs') or {}).items():
        for t in targets if isinstance(targets, list) else [targets]:
            try:
                n = int(t)
            except (TypeError, ValueError):
                continue
            if d in EXIT_SIDES and n in mm and mm[n]['terrain'] in WATER:
                sides.add(EXIT_SIDES[d])
    return [s for s in SIDES if s in sides]


def sentences(text):
    return re.split(r'(?<=[.!?])\s+', ' '.join((text or '').split()))


def ways_through(mm):
    """(room, side name) for every compass side a way leads through: the room's own exit, or another's into it."""
    back = {'north': 'south', 'south': 'north', 'east': 'west', 'west': 'east'}
    ways = set()
    for i, room in mm.items():
        for d, targets in (room.get('exs') or {}).items():
            if d not in EXIT_SIDES:
                continue
            ways.add((i, EXIT_SIDES[d]))
            for t in targets if isinstance(targets, list) else [targets]:
                try:
                    ways.add((int(t), back[EXIT_SIDES[d]]))
                except (TypeError, ValueError):
                    pass
    return ways


def stands_on(reading):
    said = (reading.get('verdicts') or {}).get('stance')
    if not (isinstance(said, list) and len(said) >= 3 and said[1] in QUOTED):
        return None
    kinds = {str(row[2]).strip().lower() for row in reading.get('features') or []
             if isinstance(row, list) and len(row) >= 4 and row[0] == 'place' and row[1] == 'kind' and row[3] in QUOTED}
    on = RAISED.get(said[0])
    if said[0] == 'aloft_tree' and kinds & PLATFORMS:
        on = 'tree'
    if said[0] == 'on_water' and 'ship' in kinds:
        on = 'ship'
    if on is None:
        return None
    return {'on': on, 'evidence': 'reading (tools/readings_place.py, FIX.2048): stance %s %s "%s"' % (said[0], said[1], said[2])}


def plan(mm, index, readings):
    at_cell = {tuple((r.get('at') or [0, 0, 0])[:3]): i for i, r in mm.items()}
    ways = ways_through(mm)
    count = collections.Counter()
    rooms = {}
    for key, r in readings.items():
        i = index.get(key)
        if i is None:
            continue
        for row in r.get('features') or []:
            if not (isinstance(row, list) and len(row) >= 4 and row[0] == 'place' and row[1] == 'kind'):
                continue
            kind = KINDS.get(str(row[2]).strip().lower())
            if kind is None:
                continue
            if row[3] not in QUOTED:
                count['not quoted'] += 1
                continue
            if r.get('text_hash') != rr.text_hash(mm, i):
                count['reading not current'] += 1
                continue
            ground = (r.get('verdicts') or {}).get('ground')
            ground = ground[0] if isinstance(ground, list) and ground else ''
            quote = str(row[4]) if len(row) > 4 else ''
            if quote and any(quote in t and ELSEWHERE.search(t) for t in sentences(mm[i].get('desc') or '')):
                count['the place is beside the room, not the room: left out'] += 1
                break
            if kind == 'landing' and STAIRS.search(mm[i].get('desc') or ''):
                count['a stair\'s landing: left out'] += 1
                break
            if kind == 'landing' and str(ground).lower() not in BUILT:
                count['a landing place, ground not built: left out'] += 1
                break
            text = '%s . %s' % (mm[i].get('name') or '', ' '.join((mm[i].get('desc') or '').split()))
            entry = {'kind': kind, 'deck': deck_of(kind, ground, text), 'water_sides': water_sides(mm, at_cell, i, ways),
                     'evidence': 'reading (tools/readings_place.py, FIX.73): %s %s "%s"; ground %s'
                                 % (row[2], row[3], str(row[4]) if len(row) > 4 else '', ground or 'unsaid')}
            ruin = [m.group(0) for m in RUINED.finditer(text)]
            if ruin:
                entry['ruined'] = True
                entry['evidence'] += '; ruined: "%s"' % '", "'.join(ruin)
                count['ruined'] += 1
            rooms[key] = {'waterfront': entry}
            count['written, ' + kind] += 1
            if not entry['water_sides']:
                count['no water beside it on the map'] += 1
            break
    for key, r in readings.items():
        i = index.get(key)
        found = stands_on(r) if i is not None else None
        if found is None:
            continue
        if r.get('text_hash') != rr.text_hash(mm, i):
            count['reading not current'] += 1
            continue
        rooms.setdefault(key, {})['stands_on'] = found
        count['stands on, ' + found['on']] += 1
    report = collections.OrderedDict()
    report['counts'] = dict(sorted(count.items()))
    report['rooms written'] = len(rooms)
    return rooms, report


def layer(rooms, report):
    return overlay_layer.layer(
        comment=[
            'GENERATED by tools/readings_place.py (TODO FIX.73, first step: data only) from the room readings\' quoted '
            'place kinds: per room `waterfront` {kind (pier, jetty, dock, landing, quay), deck (planks, logs, stone), '
            'water_sides, ruined?, evidence}: decks over water and quays\' stone edges (FIX.73), sea edges (FIX.69(a)); and `stands_on` '
            '{on (building, tree, ship), evidence}: what a raised room stands on (FIX.2048). A SHIPPED layer '
            '(MapOverlay.DEFAULTS) under readings.json and every hand layer. Never edit by hand: run the tool again.',
            'Rooms written: %d.' % report['rooms written'],
        ],
        rooms=rooms,
    )


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--readings', default=rr.READINGS)
    ap.add_argument('--out', default=LAYER)
    a = ap.parse_args()
    mm = rr.load(a.map)
    _, index = rr.by_key(mm)
    rooms, report = plan(mm, index, rr.stored_readings([a.readings]))
    print(json.dumps(report, ensure_ascii=False, indent=1))
    overlay_layer.write_layer(a.out, layer(rooms, report))
    print('wrote', a.out, '(%d rooms)' % len(rooms))


if __name__ == '__main__':
    main()
