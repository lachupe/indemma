#!/usr/bin/env python3
"""The geometry check (docs/tasks/archive/height-field/SPEC.md section 6).

    tools/geometry_check.py BEFORE.json AFTER.json

Both are census files from tools/arrow_census.gd (the shipped layers, the same map). Per room key it compares
frame, space, rect, scale, realised, cell[0..1], at[0] and at[2] (within 0.001). It fails on any difference, on a room
missing from either file, or on a higher arrow count. It prints the changes of cell[2] (storeys) and at[1] (heights) as
a summary by area, and lists the storey changes. The Unqalome guard: the rooms of frame patch:mume:7103648 must keep
at[1] within 0.05.
"""
import json, sys
from collections import defaultdict

TOL, UNQ_TOL = 0.001, 0.05
UNQ_FRAME = 'patch:mume:7103648'
UNQ_SPACES = ('patch:mume:7103648', 'keep:mume:12182505')


def arrows(rooms):
    return sum(1 for r in rooms.values() for w in r['ways'] if w[2] == 'arrow')


def close(a, b, tol=TOL):
    return len(a) == len(b) and all(abs(x - y) <= tol for x, y in zip(a, b))


def main():
    squeezed = set()
    args = []
    for arg in sys.argv[1:]:
        if arg.startswith('--squeezed='):        # heights.json: the rooms its story halved with an occupant (round 3) may change rect and centre
            squeezed = {e['room'] for e in json.load(open(arg.split('=', 1)[1])).get('squeezed', [])}
        else:
            args.append(arg)
    if len(args) != 2:
        print(__doc__)
        return 2
    A = json.load(open(args[0]))['rooms']
    B = json.load(open(args[1]))['rooms']
    fails = []
    for k in sorted(set(A) - set(B)):
        fails.append('room %s missing from AFTER' % k)
    for k in sorted(set(B) - set(A)):
        fails.append('room %s missing from BEFORE' % k)
    storeys, heights = [], defaultdict(list)
    unq_n = 0
    for k in sorted(set(A) & set(B)):
        a, b = A[k], B[k]
        for f in ('frame', 'space', 'realised'):
            if a[f] != b[f]:
                fails.append('%s %s: %s %r -> %r' % (k, a['name'], f, a[f], b[f]))
        for f in ('rect', 'scale'):
            if k in squeezed:
                continue
            x, y = a[f], b[f]
            x = x if isinstance(x, list) else [x]
            y = y if isinstance(y, list) else [y]
            if not close(x, y):
                fails.append('%s %s: %s %r -> %r' % (k, a['name'], f, a[f], b[f]))
        if not close(a['cell'][:2], b['cell'][:2]):
            fails.append('%s %s: cell %r -> %r' % (k, a['name'], a['cell'], b['cell']))
        for i in (0, 2):
            if k not in squeezed and abs(a['at'][i] - b['at'][i]) > TOL:
                fails.append('%s %s: at[%d] %r -> %r' % (k, a['name'], i, a['at'][i], b['at'][i]))
        if a['cell'][2] != b['cell'][2]:
            storeys.append((k, a['name'], a['area'], a['cell'][2], b['cell'][2]))
        dy = b['at'][1] - a['at'][1]
        if abs(dy) > TOL:
            heights[a['area'] or '(no area)'].append(dy)
        if a['frame'] == UNQ_FRAME or b['frame'] == UNQ_FRAME or a['space'] in UNQ_SPACES:
            unq_n += 1
            if abs(dy) > UNQ_TOL:
                fails.append('UNQALOME %s %s: at[1] %r -> %r' % (k, a['name'], a['at'][1], b['at'][1]))
    na, nb = arrows(A), arrows(B)
    if nb > na:
        fails.append('arrow count rose: %d -> %d' % (na, nb))
    print('rooms: before %d, after %d; arrows: %d -> %d; Unqalome rooms checked: %d' % (len(A), len(B), na, nb, unq_n))
    print('cell[2] (storey) changes: %d' % len(storeys))
    if squeezed:
        print('squeezed rooms (rect and centre may change): %d' % len(squeezed))
    by = defaultdict(int)
    for s in storeys:
        by[s[2] or '(no area)'] += 1
    for area, n in sorted(by.items(), key=lambda t: -t[1]):
        print('  storeys  %5d  %s' % (n, area))
    for s in storeys[:200]:
        print('  storey change %s %s [%s]: %d -> %d' % (s[0], s[1], s[2], s[3], s[4]))
    print('at[1] (height) changes: %d rooms' % sum(len(v) for v in heights.values()))
    for area, v in sorted(heights.items(), key=lambda t: -len(t[1])):
        print('  heights  %5d  %-35s mean %+.2f max |d| %.2f' % (len(v), area, sum(v) / len(v), max(abs(x) for x in v)))
    if fails:
        print('FAIL: %d problems' % len(fails))
        for f in fails[:100]:
            print('  ' + f)
        return 1
    print('OK')
    return 0


sys.exit(main())
