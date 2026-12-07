#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import json
import math
import os
import sqlite3
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake import touched  # noqa: E402
from bake.grid import CELL_UNITS, FINE  # noqa: E402
from bake.planes_keep import MARGIN_CELLS  # noqa: E402
from bake.surface_blades import NOTCH_BACK, NOTCH_FLAT, NOTCH_SIDE  # noqa: E402
from bake.surface_recipe import LAND_BLOCK_CELLS, OVERLAP_CELLS, TILE_CELLS  # noqa: E402

STAGES = ("land", "world")


def notch_rects(ledges, box, rows, columns):
    reach = NOTCH_FLAT + NOTCH_BACK + NOTCH_SIDE
    out = []
    for ledge in ledges:
        course = ledge.get("course") or []
        if len(course) < 4:
            continue
        lanes = course[1:-1]
        for a, b in zip(lanes[:-1], lanes[1:]):
            lo = (min(a[0], b[0]) - reach, min(a[2], b[2]) - reach)
            hi = (max(a[0], b[0]) + reach, max(a[2], b[2]) + reach)
            i0 = max(int(math.floor((lo[0] / CELL_UNITS - (box["west"] - 0.5)) * FINE - 0.5)), 0)
            i1 = min(int(math.ceil((hi[0] / CELL_UNITS - (box["west"] - 0.5)) * FINE - 0.5)) + 1, columns)
            j0 = max(int(math.floor(((box["north"] + 0.5) + lo[1] / CELL_UNITS) * FINE - 0.5)), 0)
            j1 = min(int(math.ceil(((box["north"] + 0.5) + hi[1] / CELL_UNITS) * FINE - 0.5)) + 1, rows)
            if i0 < i1 and j0 < j1:
                out.append((j0, j1, i0, i1))
    return out


def blocks_met(mask, size):
    rows, columns = mask.shape
    met = set()
    for j, i in zip(*np.nonzero(mask)):
        met.add((int(j) // size, int(i) // size))
    return met, math.ceil(rows / size) * math.ceil(columns / size)


def windows_met(mask, core, overlap):
    rows, columns = mask.shape
    met = set()
    for j, i in zip(*np.nonzero(mask)):
        for ty in range(max(int(j) - overlap, 0) // core, min(int(j) + overlap, rows - 1) // core + 1):
            for tx in range(max(int(i) - overlap, 0) // core, min(int(i) + overlap, columns - 1) // core + 1):
                met.add((ty, tx))
    return met


def ledge_report(world):
    with open(os.path.join(world, "world.json"), encoding="utf-8") as handle:
        meta = json.load(handle)
    with open(os.path.join(world, "ledges.json"), encoding="utf-8") as handle:
        ledges = json.load(handle).get("ledges", [])
    box = meta["box"]
    rows, columns = meta["height_fine"]["height"], meta["height_fine"]["width"]
    rects = notch_rects(ledges, box, rows, columns)
    mask = np.zeros((rows, columns), bool)
    for j0, j1, i0, i1 in rects:
        mask[j0:j1, i0:i1] = True
    points = int(mask.sum())
    cells, all_cells = blocks_met(mask, FINE)
    blocks, all_blocks = blocks_met(mask, LAND_BLOCK_CELLS * FINE)
    cores, all_cores = blocks_met(mask, TILE_CELLS * FINE)
    windows = windows_met(mask, TILE_CELLS * FINE, OVERLAP_CELLS * FINE)
    surface_tiles = ((meta.get("surface") or {}).get("timing") or {}).get("tiles")
    lines = ["ledges shipped: %d (planned %s), %d lane stretches" % (len(ledges), (meta.get("ledges") or {}).get("planned"), len(rects)),
             "the notch's rectangles (an upper bound of the points a notch may lower): %d of %d fine points (%.4f %%)" % (
                 points, rows * columns, 100.0 * points / (rows * columns)),
             "  cells met: %d of %d (%.3f %%)" % (len(cells), all_cells, 100.0 * len(cells) / all_cells),
             "  land blocks of %d cells met: %d of %d (%.2f %%)" % (LAND_BLOCK_CELLS, len(blocks), all_blocks, 100.0 * len(blocks) / all_blocks),
             "  surface tiles whose core holds a notch point: %d; whose window does: %d; of %s solved tiles" % (
                 len(cores), len(windows), surface_tiles if surface_tiles is not None else "?")]
    path = os.path.join(world, "planes_faces.json")
    if os.path.exists(path):
        with open(path, encoding="utf-8") as handle:
            planes = json.load(handle)
        tiles = [t for t in planes.get("tiles", []) if t.get("cells")]
        cells_of = [tuple(t["cells"]) for t in tiles]
        seconds = [float(t.get("seconds") or 0.0) for t in tiles]
        for margin in (0, MARGIN_CELLS):
            grown = [touched.grow(touched._ledge_rect(x, box), margin) for x in ledges if x.get("course")]
            met = sorted(set(touched.planes_tiles(grown, cells_of, box)))
            lines.append("  planes tiles a course's rectangle grown by %d cells meets: %d of %d (%.0f %%), %.1f of %.1f tile seconds (%.0f %%)" % (
                margin, len(met), len(tiles), 100.0 * len(met) / max(len(tiles), 1), sum(seconds[k] for k in met), sum(seconds),
                100.0 * sum(seconds[k] for k in met) / max(sum(seconds), 1e-9)))
        timing = planes.get("timing") or {}
        lines.append("  the planes stage that wrote this folder: %.1f s; %s" % (
            float(planes.get("seconds") or 0.0), ", ".join("%s %.1f" % kv for kv in sorted(timing.items(), key=lambda kv: -kv[1]))))
    timing = (meta.get("surface") or {}).get("timing") or {}
    if timing:
        lines.append("  the surface that wrote this folder: %s" % ", ".join(
            "%s %s" % (k, timing[k]) for k in ("read_back", "solve", "notch", "outputs", "paint", "total", "tiles", "tiles_cached") if k in timing))
    return lines


def stage_kinds(db):
    pairs = collections.defaultdict(dict)
    for (kind,) in db.execute("SELECT DISTINCT kind FROM piece WHERE hash IS NOT NULL"):
        parts = kind.split(".")
        for at, part in enumerate(parts):
            if part in STAGES:
                pairs[".".join(parts[:at] + ["*"] + parts[at + 1:])][part] = kind
                break
    return {name: kinds for name, kinds in pairs.items() if len(kinds) == 2}


def store_report(path):
    db = sqlite3.connect("file:%s?mode=ro" % path, uri=True)
    try:
        lines = []
        codes = dict(db.execute("SELECT name, code FROM step"))
        for name, kinds in sorted(stage_kinds(db).items()):
            held = {stage: dict(db.execute("SELECT key, hash FROM piece WHERE kind=? AND hash IS NOT NULL", (kind,))) for stage, kind in kinds.items()}
            land, world = held["land"], held["world"]
            both = set(land) & set(world)
            same = sum(1 for key in both if land[key] == world[key])
            steps = {stage: kind.rsplit(".", 1)[0] for stage, kind in kinds.items()}
            code = "same code key" if codes.get(steps["land"]) == codes.get(steps["world"]) else "code keys differ or unknown"
            lines.append("%-44s same %6d  differ %6d  land only %6d  world only %6d  (%s)" % (
                name, same, len(both) - same, len(set(land) - both), len(set(world) - both), code))
        return lines or ["no kind of the store has both a land and a world stage"]
    finally:
        db.close()


def main(argv=None):
    parser = argparse.ArgumentParser(description="What a release's stage 2 (the ledges notched) can differ in from its stage 1 (no ledges): "
                                     "`ledges WORLD` reads a baked world folder and counts what the notch's rectangles reach (fine points, cells, land "
                                     "blocks, surface tiles, planes tiles); `store [FILE]` reads the piece store and counts, for every kind kept once a "
                                     "stage (planes.land.tile and planes.world.tile ...), the pieces whose bytes are the same in both. Reads only.")
    parser.add_argument("what", choices=("ledges", "store"))
    parser.add_argument("path", nargs="?", default=None)
    args = parser.parse_args(argv)
    if args.what == "ledges":
        from bake.common import PROJECT
        lines = ledge_report(args.path or os.path.join(PROJECT, "data", "world"))
    else:
        from bake.store import store_path
        lines = store_report(args.path or store_path())
    print("\n".join(lines))
    return 0


if __name__ == "__main__":
    sys.exit(main())
