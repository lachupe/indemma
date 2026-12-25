#!/usr/bin/env python3
"""The fine land across one side of two rooms, pass by pass (FEAT.226 round 5: why a planes face ended a ramp).

    python3 tools/side_trace.py TRIAL A B [--along=0.25,0.5,0.75] [--reach=8] [--out=WORLD]

TRIAL is a bake's scratch folder kept by hand, with its snapshot runs.
A and B are two rooms whose cells share a side (the same z). For lines across that side (at the fractions --along of it), each reaching
--reach points into both cells, it prints the land:
  - in every snapshot of each run (runs/*/NN-name: the world's height_fine at a stage, a planes probe's height.npz);
  - in --out's height_fine.bin (the preview's output), when given.
So the pass that turned a face into a ramp is the first row where the step across the side goes soft. It reads only; nothing is baked.
What one planes tile did there, step by step: tools/planes_tile_replay.py.
"""
import argparse
import glob
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.environ.setdefault("PYTHONHASHSEED", "0")
from bake.shared.grid import FINE  # noqa: E402
from bake.shared.world_io import read_fine_grid  # noqa: E402


def map_cells(map_path, ids):
    from bake.shared import mapxml
    want = set(ids)
    return {r.id: (r.x, r.y, r.z) for r in mapxml.rooms_of(map_path) if r.id in want}


def lines_across(a, b, box, along, reach):
    """The point lines across the side of cells a and b (x, y): [(fraction, [(row, column)...] from a's side into b's)]."""
    (xa, ya), (xb, yb) = a[:2], b[:2]
    if abs(xa - xb) + abs(ya - yb) != 1:
        raise SystemExit("side_trace.py: the rooms' cells do not share a side: %s %s" % (a, b))
    col0, row0 = (min(xa, xb) - box["west"]) * FINE, (box["north"] - max(ya, yb)) * FINE
    out = []
    for f in along:
        k = int(round(f * FINE - 0.5))
        if xa == xb:            # north/south: the side is the row line between the cells
            edge = row0 + FINE                       # the first row of the southern cell
            rows = range(edge - reach, edge + reach)
            pts = [(r, col0 + k) for r in rows]
            if ya < yb:          # a is the southern one: from a into b runs north
                pts = pts[::-1]
        else:
            edge = col0 + FINE
            pts = [(row0 + k, c) for c in range(edge - reach, edge + reach)]
            if xa > xb:
                pts = pts[::-1]
        out.append((f, pts))
    return out


def fmt(vals):
    return " ".join("%5.1f" % v if np.isfinite(v) else "    ." for v in vals)


def snapshot_fields(run):
    """[(name, fine array)] of a snapshot run, in its order."""
    doc = json.load(open(os.path.join(run, "run.json")))
    for snap in doc.get("snapshots", []):
        folder = os.path.join(run, snap["folder"])
        npz = os.path.join(folder, "height.npz")
        if os.path.exists(npz) and "fine" in np.load(npz).files:      # (a stage before fine_field keeps the coarse land: no row)
            yield snap["name"], np.load(npz)["fine"]
        elif not os.path.exists(npz) and os.path.exists(os.path.join(folder, "world", "world.json")):
            world = os.path.join(folder, "world")
            yield snap["name"], read_fine_grid(world, json.load(open(os.path.join(world, "world.json"))))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("trial")
    ap.add_argument("a")
    ap.add_argument("b")
    ap.add_argument("--along", default="0.25,0.5,0.75")
    ap.add_argument("--reach", type=int, default=8)
    ap.add_argument("--out", default=None, help="a world folder whose height_fine.bin is the last row (the preview's output)")
    args = ap.parse_args(argv)
    runs = sorted(d for d in glob.glob(os.path.join(args.trial, "runs", "*")) if os.path.exists(os.path.join(d, "run.json")))
    if not runs:
        raise SystemExit("side_trace.py: no snapshot runs in %s/runs" % args.trial)
    first = json.load(open(os.path.join(runs[0], "run.json")))["argv"]
    map_path = first[first.index("--map") + 1]
    cells = map_cells(map_path, [args.a, args.b])
    box = None
    for run in runs:
        for world_json in glob.glob(os.path.join(run, "*", "world", "world.json")):
            box = json.load(open(world_json))["box"]
            break
        if box:
            break
    lines = lines_across(cells[args.a], cells[args.b], box, [float(v) for v in args.along.split(",")], args.reach)
    print("side %s %s -> %s %s: %d points each way, a's points first" % (args.a, cells[args.a], args.b, cells[args.b], args.reach))
    for run in runs:
        print("\n== run %s" % os.path.basename(run))
        fields = list(snapshot_fields(run))
        for f, pts in lines:
            print("  along %.2f" % f)
            for name, arr in fields:
                print("    %-24s %s" % (name[:24], fmt([float(arr[r, c]) for r, c in pts])))
    if args.out:
        arr = read_fine_grid(args.out, json.load(open(os.path.join(args.out, "world.json"))))
        print("\n== output %s" % args.out)
        for f, pts in lines:
            print("  along %.2f  %s" % (f, fmt([float(arr[r, c]) for r, c in pts])))


if __name__ == "__main__":
    main()
