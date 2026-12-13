#!/usr/bin/env python3
"""FEAT.126 stage 3: the before/after table of the sample rooms, from two props dumps (the Godot word dump, gone with FEAT.606):
what each room shows before (the base checkout's room_items: the word rules, the old readings layer, the hand layers) and
after (this branch: the props layer, the hand layers), as kinds, counts and sides.

    tools/feat126_sample_table.py BEFORE.json AFTER.json [--names=names.json]

Each prop is `kind xN @sides` with `[origin]`. `lost` and `gained` are the kinds that differ, `moved` those on other sides.
"""
import collections
import json
import sys


def shape(items):
    kinds = collections.OrderedDict()
    for item in items:
        name = item['prop']
        kind = name.split('@')[0].split(':')[0]
        side = name.split('@')[1] if '@' in name else ''
        row = kinds.setdefault(kind, {'n': 0, 'sides': [], 'origins': set(), 'looks': set()})
        row['n'] += 1
        if side:
            row['sides'].append(side)
        if ':' in name.split('@')[0]:
            row['looks'].add(name.split('@')[0].split(':', 1)[1])
        row['origins'].add(item.get('origin', ''))
    return kinds


def text(kinds):
    if not kinds:
        return '(none)'
    out = []
    for kind, row in kinds.items():
        s = kind + (' x%d' % row['n'] if row['n'] > 1 else '')
        if row['looks']:
            s += ':' + '/'.join(sorted(row['looks']))
        if row['sides']:
            s += ' @' + ','.join(sorted(row['sides']))
        s += ' [' + '/'.join(sorted(o for o in row['origins'] if o)) + ']'
        out.append(s)
    return '; '.join(out)


def main():
    before = json.load(open(sys.argv[1]))['rooms']
    after = json.load(open(sys.argv[2]))['rooms']
    for rid in before:
        b, a = shape(before[rid]['today']), shape(after.get(rid, {'today': []})['today'])
        lost = [k for k in b if k not in a]
        gained = [k for k in a if k not in b]
        moved = [k for k in b if k in a and sorted(b[k]['sides']) != sorted(a[k]['sides'])]
        counts = [k for k in b if k in a and b[k]['n'] != a[k]['n']]
        print('room %s' % rid)
        print('  before: ' + text(b))
        print('  after:  ' + text(a))
        print('  lost: %s | gained: %s | moved: %s | count changed: %s' % (', '.join(lost) or '-', ', '.join(gained) or '-',
                                                                           ', '.join(moved) or '-', ', '.join(counts) or '-'))


if __name__ == '__main__':
    main()
