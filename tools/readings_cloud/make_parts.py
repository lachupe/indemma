#!/usr/bin/env python3
"""A cut of one large place BY CONNECTION, for the fallback of TASK.md in data/world/readings/cloud/ ("If a place does not fit").

    python3 tools/readings_cloud/make_parts.py --map=../adra.xml --space=patch:mume:5398320 [--max-rooms=90] [--json=FILE]

It reads nothing but the place's exits (tools/place_reading.py's bundle: the rooms and the exits between them) and
proposes parts of at most --max-rooms rooms, cut where the fewest exits join two groups of rooms. It never looks at a
room's level on any map: a cut along storeys as drawn would assume the layout the reading is there to question.

How. The rooms and the exits inside the place are a graph (an exit one way counts as a join). A group too large is
cut in two: from every room in turn the rooms are taken in the order a walker reaches them (breadth first), and every
cut of that order that leaves each side at least --min-share of the group is tried; the cut with the fewest exits
across wins (among equals the more even one), and single rooms then change sides while that lowers the count. The
halves are cut again until every part fits.

Printed: each part with its rooms, the SEAMS (every exit across two parts, with both rooms), and for each part the
rooms it also holds from across its seams: `--overlap` steps beyond each seam (1: the room across; 2: that room's
neighbours too). --json writes {"parts": [{"part", "rooms": [keys], "across": [keys]}], "seams": [{"from", "exit",
"to", "parts": [a, b]}]} with the rooms in the bundle's order.
"""
import argparse
import collections
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
import place_reading as pr  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared import found_layer  # noqa: E402


def graph_of(data):
    """({key: set of keys joined to it inside the place}, [(from, exit, to)] every exit inside)."""
    inside = {row['key'] for row in data['rooms']}
    near, exits = {key: set() for key in inside}, []
    for row in data['rooms']:
        for direction, exit_ in row['exits'].items():
            to = exit_.get('to')
            if to in inside and to != row['key'] and 'RANDOM' not in exit_.get('flags', ()):
                near[row['key']].add(to)
                near[to].add(row['key'])
                exits.append((row['key'], direction, to))
    return near, exits


def crossing(near, side):
    return sum(1 for a in side for b in near[a] if b not in side)


def bisect(near, group, min_share):
    """The group in two, the fewest joins across: (one side, the other, the joins across)."""
    group = set(group)
    low = max(1, int(len(group) * min_share))
    best = None
    for seed in sorted(group):
        order, seen, queue = [], {seed}, collections.deque([seed])
        while queue:
            room = queue.popleft()
            order.append(room)
            for other in sorted(near[room] & group - seen):
                seen.add(other)
                queue.append(other)
        order += sorted(group - seen)               # a piece no way joins to the seed: it goes last
        side, across = set(), 0
        for n, room in enumerate(order[:-1], 1):
            inner = len(near[room] & side)
            across += len(near[room] & group) - 2 * inner
            side.add(room)
            if low <= n <= len(group) - low:
                score = (across, abs(len(group) - 2 * n))
                if best is None or score < best[0]:
                    best = (score, set(side))
    if best is None:
        half = sorted(group)[:len(group) // 2]
        return set(half), group - set(half), crossing({k: near[k] & group for k in group}, set(half))
    side = best[1]
    moved = True
    while moved:                                    # single rooms change sides while that lowers the count
        moved = False
        for room in sorted(group):
            here = side if room in side else group - side
            if len(here) - 1 < low:
                continue
            same = len(near[room] & here)
            other = len(near[room] & group) - same
            if other > same:
                side = side - {room} if room in side else side | {room}
                moved = True
    return side, group - side, crossing({k: near[k] & group for k in group}, side)


def parts_of(near, keys, max_rooms, min_share=0.25):
    todo, done = [set(keys)], []
    while todo:
        group = todo.pop()
        if len(group) <= max_rooms:
            done.append(group)
            continue
        a, b, _ = bisect(near, group, min_share)
        todo += [a, b]
    order = {key: n for n, key in enumerate(keys)}
    return sorted(done, key=lambda part: min(order[k] for k in part))


def across_of(near, part, steps):
    reach, edge = set(part), set(part)
    for _ in range(steps):
        edge = {b for a in edge for b in near[a]} - reach
        reach |= edge
    return reach - part


def cut(data, max_rooms, overlap=1, min_share=0.25):
    near, exits = graph_of(data)
    keys = [row['key'] for row in data['rooms']]
    parts = parts_of(near, keys, max_rooms, min_share)
    of = {key: n for n, part in enumerate(parts, 1) for key in part}
    seams = [{'from': a, 'exit': d, 'to': b, 'parts': [of[a], of[b]]} for a, d, b in exits if of[a] != of[b]]
    rows = [{'part': n, 'rooms': [k for k in keys if k in part], 'across': [k for k in keys if k in across_of(near, part, overlap)]}
            for n, part in enumerate(parts, 1)]
    return {'place': data['place'], 'space': data['space'], 'rooms': len(keys), 'max_rooms': max_rooms, 'parts': rows, 'seams': seams}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--space', required=True)
    ap.add_argument('--max-rooms', type=int, default=90)
    ap.add_argument('--overlap', type=int, default=1)
    ap.add_argument('--min-share', type=float, default=0.25)
    ap.add_argument('--json', default='')
    a = ap.parse_args()
    if not a.map:
        ap.error('--map, or a map in the store')
    args = argparse.Namespace(map=a.map, found=found_layer.PATH,
                              match=os.path.join(ROOT, 'data', 'world', 'pandora_match.json'))
    mm, keys, index, found, match = pr.loaded(args)
    data = pr.bundle(mm, keys, index, found, match, {}, a.space)
    out = cut(data, a.max_rooms, a.overlap, a.min_share)
    name = {row['key']: row.get('name', '') for row in data['rooms']}
    ways = sum(1 for s in out['seams'] if s['exit'] in ('up', 'down'))
    pairs = {frozenset((s['from'], s['to'])) for s in out['seams']}
    print('%s: %d rooms in %d parts of at most %d; %d pairs of rooms joined across a seam (%d exits, %d of them ways up or down)' % (
        a.space, out['rooms'], len(out['parts']), a.max_rooms, len(pairs), len(out['seams']), ways))
    for row in out['parts']:
        names = collections.Counter(name[k] for k in row['rooms'])
        print('part %d: %d rooms, and %d from across its seams; mostly %s' % (
            row['part'], len(row['rooms']), len(row['across']), ', '.join('%s (%d)' % pair for pair in names.most_common(3))))
    for s in out['seams']:
        print('  seam %d|%d: %s %s (%s) -> %s (%s)' % (s['parts'][0], s['parts'][1], s['from'], s['exit'], name[s['from']], s['to'], name[s['to']]))
    if a.json:
        with open(a.json, 'w', encoding='utf-8') as handle:
            json.dump(out, handle, ensure_ascii=False, indent=1)
            handle.write('\n')
    return 0


if __name__ == '__main__':
    sys.exit(main())
