#!/usr/bin/env python3
"""How many town roads change their look from room to room (FEAT.248: the user's 117089 Old East Road in Bree, 2026-11-12,
"four road looks meet at one crossing"). Reads the map and the overlay layers only (no bake, no Godot): seconds.

A street's look is what its floor is drawn in, as MaterialRule.street_floor() resolves it for a room of terrain CITY:
the room's hand `streets`, else its words' `materials.floor` (the highest overlay layer's, bake/inputs/room_materials.py: earth, sand, gravel, cobbles, broken; a
floor of other stone is the paving, "flags"), else its area's `streets`, else earth for a timber culture, else flags.
The road ribbon follows it (MaterialRule.STREET_ROADS: earth a dirt road, sand and gravel a gravel road, else the paved road).

A road is the rooms of terrain CITY joined by exits that bear one name (all of "Old East Road" in Bree). Counted:

  road borders with two looks        two rooms of one road side by side whose looks differ
  road borders with two pavings      ... both paved with stone (flags and cobbles): one road read two ways, the class
                                     tools/readings_materials.py's road_floors() removes (ratchet to 0)
  roads with more than one look      roads of two rooms or more drawn in more than one look
  crossings with more than one look  rooms of three ways or more whose own look and their neighbours' (any road) differ
  crossings where one road changes   ... where a neighbour of the crossing's own road differs from it

Where a road's words change (paving into earth, a stretch of broken stones) the look changes too, at that room: the
census counts those, but only the two-pavings rows are a fault.

  python3 -m bake.tools.road_looks_census [--map=...] [--list=N] [--json]
"""
import argparse
import collections
import json
import os
import sys

from bake.inputs import room_materials
from bake.inputs import room_reading as rr
from bake.shared import paths as store_paths
from bake.surface import road_surfaces

OVERLAYS = os.path.join(rr.ROOT, 'data', 'overlays')
PAVINGS = ('flags', 'cobbles')


def _rooms(name):
    with open(os.path.join(OVERLAYS, name), encoding='utf-8') as handle:
        return json.load(handle)


STREETS = road_surfaces.recorded_streets()     # found.json's bake.streets (MaterialRule.street_floor(), shipped by the found refresh)


def look_of(room_id, materials):
    """The street look of a CITY room: its recorded street (bake/road_surfaces.recorded_streets()), its people's stone where paved."""
    return road_surfaces.street_surface(STREETS.get(str(room_id), "flags"), materials)


def neighbours(mm, i):
    """The rooms joined to `i` by an exit either way, with their direction from `i` where it is i's own exit."""
    out = set()
    for d in rr.exit_dirs(mm[i]):
        out.update(t for t in mm[i]['exs'][d] if t in mm and t != i)
    return out


def census(mm, keys, regions, materials):
    """`materials`: room_materials.resolve()'s {key: materials row}."""
    hand = regions.get('rooms', {})
    areas = regions.get('areas', {})
    city = [i for i, r in mm.items() if r['terrain'] == 'CITY']
    look = {}
    for i in city:
        key = keys.get(i, '')
        look[i] = look_of(i, materials.get(key) or {})
    joined = collections.defaultdict(set)
    for i in city:
        for t in neighbours(mm, i):
            if t in look:
                joined[i].add(t)
                joined[t].add(i)
    # Roads: components of same-named CITY rooms.
    road_of, roads = {}, []
    for i in sorted(city):
        if i in road_of:
            continue
        comp, todo = [], [i]
        road_of[i] = len(roads)
        while todo:
            at = todo.pop()
            comp.append(at)
            for t in joined[at]:
                if t not in road_of and mm[t]['name'] == mm[i]['name']:
                    road_of[t] = len(roads)
                    todo.append(t)
        roads.append(sorted(comp))
    found = collections.defaultdict(list)
    for i in city:
        for t in joined[i]:
            if i < t and road_of[i] == road_of[t] and look[i] != look[t]:
                found['road borders with two looks'].append((i, t))
                if look[i] in PAVINGS and look[t] in PAVINGS:
                    found['road borders with two pavings'].append((i, t))
    for comp in roads:
        if len(comp) > 1 and len({look[i] for i in comp}) > 1:
            found['roads with more than one look'].append(comp[0])
    for i in city:
        if len(rr.exit_dirs(mm[i])) < 3:
            continue
        if len({look[i]} | {look[t] for t in joined[i]}) > 1:
            found['crossings with more than one look'].append(i)
        if any(road_of[t] == road_of[i] and look[t] != look[i] for t in joined[i]):
            found['crossings where one road changes'].append(i)
    counts = {name: len(found.get(name, [])) for name in (
        'road borders with two looks', 'road borders with two pavings', 'roads with more than one look',
        'crossings with more than one look', 'crossings where one road changes')}
    counts['streets'] = len(city)
    counts['roads'] = sum(1 for comp in roads if len(comp) > 1)
    return counts, found, look


def run(map_path=None):
    mm = rr.load(map_path or store_paths.map_path())
    keys, _ = rr.by_key(mm)
    return mm, census(mm, keys, _rooms('regions.json'), room_materials.resolve())


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--list', type=int, default=0, help='list up to N rooms per row')
    ap.add_argument('--json', action='store_true')
    a = ap.parse_args()
    mm, (counts, found, look) = run(a.map)
    if a.json:
        print(json.dumps(counts, indent=1))
        return
    for name, n in counts.items():
        print('%-36s %d' % (name, n))
        for item in found.get(name, [])[:a.list]:
            ids = item if isinstance(item, tuple) else (item,)
            print('    ' + ' | '.join('%d %s (%s)' % (i, mm[i]['name'], look[i]) for i in ids))


if __name__ == '__main__':
    main()
