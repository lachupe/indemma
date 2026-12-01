#!/usr/bin/env python3
"""Survey the user's old Pandora map against MMapper's export (docs/current/map-knowledge.md, "The Pandora map").

Read-only. Loads the MMapper export (mmapper2xml) and a Pandora map (version 1 of 2013/2015 with '|' line breaks,
or version 2 of 2026), pairs rooms whose name and whitespace-normalised description are unique in both, and prints:

  stats    per MMapper area: rooms paired, Pandora z levels and range (the 3D evidence)
  regions  per Pandora room region (2013/2015 files only): Pandora and MMapper boxes, z range
  joins    exits of a MMapper box leaving it (the long joins of a displaced sheet such as NOC's)
  sample   a few paired rooms of an area with both coordinates

  tools/pandora_survey.py stats   [--map=adra.xml] [--pandora=mume.xml]
  tools/pandora_survey.py regions [--pandora=...]
  tools/pandora_survey.py joins   --box=425,469,-110,-78
  tools/pandora_survey.py sample  --area="the Redhorn Pass"

The Pandora file the plan uses is pandoramapper210_530/mume.xml (2015) from
pandoramapper210_530.7z (see tools/store_paths.py pandora); extract it with
  7z e pandoramapper210_530.7z pandoramapper210_530/mume.xml -o<dir>
The 2026 release/map_with_region.xml is MMapper's grid times two with z flattened and carries no 3D.
"""
import argparse
import collections
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import paths as store_paths  # noqa: E402  (the default map, S1)
from bake.pandora_survey import DIRS, key, load_mmapper, load_pandora, pair  # noqa: E402,F401


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('what', choices=['stats', 'regions', 'joins', 'sample'])
    ap.add_argument('--map', default=store_paths.map_path())
    ap.add_argument('--pandora', default=store_paths.pandora())
    ap.add_argument('--box', default='425,469,-110,-78', help='west,east,south,north in MMapper cells')
    ap.add_argument('--area', default='Goblin-town')
    a = ap.parse_args()
    mm, pd = load_mmapper(a.map), load_pandora(a.pandora)
    pairs = pair(mm, pd)
    print(f'# {len(mm)} MMapper rooms, {len(pd)} Pandora rooms, {len(pairs)} paired by unique name+description')
    if a.what == 'stats':
        by = collections.defaultdict(list)
        for i, r in mm.items():
            by[r['area'] or '-'].append(i)
        for area, ids in sorted(by.items(), key=lambda kv: -len(kv[1])):
            z = [pd[pairs[i]]['z'] for i in ids if i in pairs]
            if z:
                print(f'{area:28s} rooms {len(ids):5d} paired {len(z):5d} pandora z levels {len(set(z)):3d} '
                      f'{min(z)}..{max(z)}  mmapper z levels {len(set(mm[i]["z"] for i in ids))}')
    elif a.what == 'regions':
        back = {p: m for m, p in pairs.items()}
        by = collections.defaultdict(list)
        for i, r in pd.items():
            if r['region'] not in ('', 'default'):
                by[r['region']].append(i)
        for g, ids in sorted(by.items(), key=lambda kv: -len(kv[1])):
            px, py, pz = ([pd[i][c] for i in ids] for c in 'xyz')
            m = [mm[back[i]] for i in ids if i in back]
            box = (f'x{min(r["x"] for r in m)}..{max(r["x"] for r in m)} y{min(r["y"] for r in m)}..{max(r["y"] for r in m)}'
                   if m else '-')
            print(f'{g:14s} {len(ids):4d} pd x{min(px)}..{max(px)} y{min(py)}..{max(py)} z{min(pz)}..{max(pz)} | mm({len(m)}) {box}')
    elif a.what == 'joins':
        w, e, s, n = (int(v) for v in a.box.split(','))
        inside = {i for i, r in mm.items() if w <= r['x'] <= e and s <= r['y'] <= n}
        for i in sorted(inside):
            for d, b in mm[i]['ex'].items():
                if b in mm and b not in inside:
                    A, B = mm[i], mm[b]
                    print(f'mm{i} {A["name"]} ({A["x"]},{A["y"]}) pd{pairs.get(i)} -{d}-> '
                          f'mm{b} {B["name"]} [{B["area"]}] ({B["x"]},{B["y"]}) pd{pairs.get(b)}')
    else:
        for i, r in mm.items():
            if r['area'] == a.area and i in pairs:
                p = pd[pairs[i]]
                print(f'mm{i} server {r["server"]} {r["name"]!r} mm({r["x"]},{r["y"]},{r["z"]}) '
                      f'pd{pairs[i]} ({p["x"]},{p["y"]},{p["z"]})')


if __name__ == '__main__':
    main()
