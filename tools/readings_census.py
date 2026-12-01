#!/usr/bin/env python3
"""The readings census (FEAT.126 stage 0; FEAT.28's props_census.py counts drawn rooms, this counts what the readings name): what the readings name and what becomes of it. Read-only; writes only to SCRATCH.

  python3 tools/readings_census.py              by kind: the registry's decision per reading kind and per prop; the
                                             undecided kinds; no map needed
  (the by-prop view of the old readings layer went with the earlier readings props tool: tools/props_bake.py's bake report
   counts every reading prop by outcome)
  python3 tools/readings_census.py --models     the kinds decided `none` (to build), ranked by rooms: the models list
  python3 tools/readings_census.py --json=FILE  also write the numbers (default: SCRATCH/readings_census.json)
"""
import argparse
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
import props_registry as pr  # noqa: E402
from bake import room_reading as rr  # noqa: E402

MATERIAL = re.compile(r'\b(stone|stones|rock|marble|granite|wood|wooden|timber|oak|iron|bronze|brass|silver|gold|golden|'
                      r'clay|brick|bone|bones|crystal|glass|mithril|copper|steel|earth|mud|turf|leather|cloth|wicker|'
                      r'reed|straw|hewn|carved|natural|rough)\b', re.I)


def scratch():
    return os.environ.get('SCRATCH') or os.environ.get('TMPDIR') or '/tmp'


def by_kind(readings, reg):
    props, rooms = collections.Counter(), collections.defaultdict(set)
    for key, r in readings.items():
        for p in r.get('props') or []:
            if isinstance(p, dict):
                k = pr.norm(p.get('kind', ''))
                props[k] += 1
                rooms[k].add(key)
    table = collections.defaultdict(lambda: [0, 0])
    for k, n in props.items():
        d = reg[k]['decision'] if k in reg else 'no row'
        table[d][0] += 1
        table[d][1] += n
    return props, rooms, table


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--models', action='store_true')
    ap.add_argument('--markdown', action='store_true', help='with --models: print only the markdown table (docs/references/readings-models-list.md)')
    ap.add_argument('--json')
    a = ap.parse_args()
    reg = pr.load()
    readings = pr.stored()
    props, rooms, table = by_kind(readings, reg)
    out = {'readings': len(readings), 'reading_props': sum(props.values()), 'kinds': len(props),
           'by_decision': {d: {'kinds': v[0], 'props': v[1]} for d, v in sorted(table.items())}}
    quiet = a.models and a.markdown
    if quiet:
        print = lambda *x: None  # noqa: E731
    print('readings %d, props %d, kinds %d' % (len(readings), sum(props.values()), len(props)))
    for d, (nk, npr) in sorted(table.items(), key=lambda kv: -kv[1][1]):
        print('  %-10s %4d kinds %6d props' % (d, nk, npr))
    wanted = pr.reading_kinds(readings)
    out['no_row'] = sorted(k for k in wanted if k not in reg)
    out['undecided'] = sorted(k for k in wanted if k in reg and reg[k]['decision'] == 'undecided')
    print('reading keys with no row: %d; undecided: %d' % (len(out['no_row']), len(out['undecided'])))
    if a.models:
        todo = sorted(((k, r) for k, r in reg.items() if r['decision'] == 'none'),
                      key=lambda kr: -len(rooms.get(kr[0], ())))
        if quiet:
            sys.stdout.write('| kind | sort | queue | rooms | props | why |\n|---|---|---|---:|---:|---|\n')
            for k, r in todo:
                sys.stdout.write('| %s | %s | %s | %d | %d | %s |\n' % (k, r['sort'], r['queue'], len(rooms.get(k, ())), props.get(k, 0), r['why']))
        for k, r in ([] if quiet else todo):
            print('  %-22s %-16s %3d rooms %3d props' % (k, r['sort'], len(rooms.get(k, ())), props.get(k, 0)))
    path = a.json or os.path.join(scratch(), 'readings_census.json')
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(out, f, indent=1)
    print('wrote', path)


if __name__ == '__main__':
    main()
