#!/usr/bin/env python3
"""Marsh pools census (FIX.474): every marsh room (water.json `marsh`) against the shipped water labels (water.bin) in its rect.

    python3 tools/marsh_census.py --world=DIR --planes=KEEP/planes1 [--rooms=ID,ID] [--json=FILE]

The rects come from a kept bake's planes tiles (release-keep/<run>/planes1 or release-keep/trials/<preview>/planes1, the tile
pickles' game.rooms[rid].rect, the points formula of planes_faces' marsh pass). Counts, per room: own points (labels of its own reach),
foreign points (another reach's water inside its rect, with that reach's level against the room's), and the design share
(round(share * points of the rect)). Prints: marsh rooms, dry (0 own points), under a quarter of the design share, rooms and points
of a neighbour's level (foreign reach whose level differs from the room's by OWN_LEVEL or more). Reads only."""
import argparse
import collections
import glob
import json
import os
import pickle
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import marsh  # noqa: E402
from bake.world_io import WorldFolder  # noqa: E402

FINE = 8


def rects_of(planes):
    out = {}
    for path in sorted(glob.glob(os.path.join(planes, "tile_*.pkl"))):
        with open(path, "rb") as handle:
            tile = pickle.load(handle)
        for rid, r in tile[2]["game"]["rooms"].items():
            if r.get("cls") == "water" and r.get("rect") is not None:
                out.setdefault(str(rid), r)
    return out


def census(world, planes, only=None):
    W = WorldFolder(world)
    box = W.box
    w = W.json("water.json")
    lvl = {r["id"]: r["level"] for r in w["reaches"]}
    lab = W.labels
    rooms = rects_of(planes)
    rows = []
    for rid, m in sorted(w["marsh"].items(), key=lambda kv: int(kv[0])):
        if only and rid not in only:
            continue
        r = rooms.get(rid)
        if r is None:
            rows.append({"rid": rid, "why": "no rect"})
            continue
        rw, rs, rww, rhh = r["rect"][:4]
        i0, i1 = int(round((rw + 0.5 - box["west"]) * FINE)), int(round((rw + rww + 0.5 - box["west"]) * FINE))
        j0, j1 = int(round((box["north"] + 0.5 - (rs + rhh)) * FINE)), int(round((box["north"] + 0.5 - rs) * FINE))
        L = lab[j0:j1, i0:i1]
        own = w["rooms"].get(rid)
        own_n = int((L == own).sum()) if own else 0
        level = lvl.get(own)
        foreign = collections.Counter(int(x) for x in L.ravel() if x > 0 and x != own)
        off = {k: c for k, c in foreign.items() if level is None or abs(lvl[k] - level) >= marsh.OWN_LEVEL}
        rows.append({"rid": rid, "name": r.get("name"), "reach": own, "level": level, "own": own_n, "design": int(round(m["share"] * L.size)),
                     "share": m["share"], "foreign_level_pts": sum(off.values()), "foreign_reaches": sorted(off)})
    return rows


def summary(rows):
    have = [r for r in rows if "own" in r]
    return {"marsh rooms": len(rows), "no rect": len(rows) - len(have), "dry": sorted(r["rid"] for r in have if r["own"] == 0),
            "under quarter share": len([r for r in have if r["own"] < 0.25 * r["design"]]),
            "neighbour level rooms": sorted(r["rid"] for r in have if r["foreign_level_pts"]),
            "neighbour level points": sum(r["foreign_level_pts"] for r in have)}


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--world", default="data/world")
    ap.add_argument("--planes", required=True)
    ap.add_argument("--rooms", default="")
    ap.add_argument("--json", default="")
    a = ap.parse_args()
    rows = census(a.world, a.planes, set(filter(None, a.rooms.split(","))))
    s = summary(rows)
    for k, v in s.items():
        print(f"{k}: {len(v) if isinstance(v, list) else v}" + (f"  {', '.join(v)}" if isinstance(v, list) and len(v) <= 40 else ""))
    if a.rooms:
        for r in rows:
            print(json.dumps(r))
    if a.json:
        with open(a.json, "w") as handle:
            json.dump({"summary": s, "rows": rows}, handle, indent=0)


if __name__ == "__main__":
    main()
