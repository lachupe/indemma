"""The paint after the planes stage (BAKE.3 step 2b): paint.bin and paint_ways.bin made on the final plates, and corridors.bin written from the
final land, each once.

    python3 bake/paint/paint_stage.py WORLD --inputs SURFACE_INPUTS.pkl                     in place (a world bake without release steps)
    python3 -m bake.paint.paint_stage --in=IN --out=OUT [--stage=world]                     release step 7p (inputs from the piece store)

The surface (tools/surface_bake.py) makes the plates, the walks and the cuts, and the planes stage (tools/planes_faces_stage.py) moves the plates'
middles and stands to its cores and lets the land follow. The paint used to be made with the surface and held against the planes stage by
contract(), which put a plate back to the bake's middle where the paint was not made for its new one. Now the surface writes paint_classes.bin
alone (the planes stage reads and changes it), and this runs after the planes stage: the surface's constraints are made again from the same inputs
(surface_bake.build_constraints(): plates, walks, rooms), each plate the planes stage moved is set to its place in WORLD's surface.json (its
middle `c`, its eight radii `r`), the paint is made on them, and the floors the walks end at and the z of their lines are read from the final
land (corridors.bin, which the planes stage reads as the surface made it, is written again here, the one place that sets its heights).

It reads and writes through one held WorldFolder and flushes once: paint.bin, paint_ways.bin, corridors.bin, and world.json in place."""
from __future__ import annotations

import argparse
import json
import os
import pickle
import sys
import time
import zlib

import numpy as np

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
if PROJECT not in sys.path:
    sys.path.insert(0, PROJECT)
from bake.paint import secret_walks  # noqa: E402
from bake.shared import ctx  # noqa: E402
from bake.shared.common import log  # noqa: E402
from bake.shared.ctx import tiles_of  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402
from bake.surface.paint_files import merge_entry, put_entry, write_paint  # noqa: E402
from bake.surface.corridor_rows import corridor_rows
from bake.surface.owned_cells import owned_cells  # noqa: E402
from bake.shared.surface_recipe import UNIT  # noqa: E402
from bake.shared.world_io import WorldFolder, read_mask  # noqa: E402


def final_plates(C, plates):
    """Each plate of the context set to where WORLD's surface.json has it (`plates`: its document's): a plate whose middle the planes stage moved
    takes the new middle (cx, cy, ci, cj) and, a natural plate, the stand's eight radii (the knots of its published rim) (the planes stage's box of the core, never under the plate's
    own `least`: no entrance rects, no clip, the cap at least the radii). A bridge, a plate that stayed, and a built plate's shape stay. Returns the ids of the plates moved."""
    moved = []
    for p in C.plates:
        fp = plates.get(p["id"])
        if fp is None or p["kind"] == "bridge":
            continue
        if list(fp["c"]) == [round(p["cx"], 3), round(p["cy"], 3)]:
            continue
        p["cx"], p["cy"] = float(fp["c"][0]), float(fp["c"][1])
        p["ci"], p["cj"] = ctx.pt_of(p["cx"], p["cy"])
        if p["kind"] not in ("built", "floor") and fp.get("rim"):
            p["radii"] = [float(v) for v in fp["rim"][::len(fp["rim"]) // 8]]
            p["cap"], p["clip"], p["rects"] = max(p["cap"], max(p["radii"])), (99.0, 99.0, 99.0, 99.0), []
            p["reach"] = p["cap"] + 10.0
        moved.append(p["id"])
    return moved


def plates_by_tile(C):
    """{(tile row, tile column): [index into C.plates]} for the plates as they stand: every tile whose window (its core and OVERLAP round it) the
    plate's reach touches, as the surface's index puts them (surface_bake.build_constraints())."""
    import collections
    out = collections.defaultdict(list)
    for k, p in enumerate(C.plates):
        r = p["reach"] / UNIT + 2
        a, b, c, d = tiles_of((p["ci"] - r, p["cj"] - r, p["ci"] + r, p["cj"] + r), ctx.OVERLAP)
        for ty in range(c, d + 1):
            for tx in range(a, b + 1):
                out[(ty, tx)].append(k)
    return out


def final_corridors(C, world, rows):
    """corridors.bin's rows (corridor_rows()) with the final land in them: each end at its room's floor (heights.json `rooms`, then `fixed`; the
    surface's where the room has none) and each point of the line at the land there (height_fine.bin, bilinear). Returns the number of rows whose
    ends changed."""
    box = world.box
    fine = world.fine.astype(np.float64)
    hdoc = world.json("heights.json")
    floor_of = {k: float(v["floor"]) for k, v in hdoc.get("rooms", {}).items() if "floor" in v}
    floor_of.update({k: float(v["floor"]) for k, v in hdoc.get("fixed", {}).items() if "floor" in v})
    changed = 0
    for row in rows:
        a, b = str(row[0]), str(row[1])
        ha, hb = floor_of.get(a, row[4]), floor_of.get(b, row[5])
        line = row[8]
        for q in range(0, len(line) - 2, 3):
            fx = (line[q] - box["west"] + 0.5) * FINE - 0.5
            fy = (box["north"] + 0.5 - line[q + 1]) * FINE - 0.5
            i0, j0 = int(np.floor(fx)), int(np.floor(fy))
            blk = fine[j0:j0 + 2, i0:i0 + 2]
            if blk.shape == (2, 2):
                tx, ty = fx - i0, fy - j0
                line[q + 2] = round(float((blk[0, 0] * (1 - tx) + blk[0, 1] * tx) * (1 - ty) + (blk[1, 0] * (1 - tx) + blk[1, 1] * tx) * ty), 3)
        if abs(ha - row[4]) > 1e-3 or abs(hb - row[5]) > 1e-3:
            changed += 1
        row[4], row[5] = round(ha, 3), round(hb, 3)
    return changed


def run(folder, inputs, answers, say=log, workers=None, store_step=None, out=None, given=None):
    """The stage on the world folder `folder`, its files written into `out` (`folder` unless given); returns its report {plates_moved,
    corridors_new_ends, paint: stats, entry: world.json `surface.paint`'s fields it sets (merge_entry())}. Without `out` it writes world.json
    with them (paint_files.merge_entry()); with `out` (a release step) world.json is the cover step's, which merges them."""
    from bake.paint import site_roads, surface_paint
    from bake.surface import constraint_pieces
    from bake.shared.common import Clock
    clock = Clock()
    t0 = time.time()
    workers = workers or ctx.machine_workers()
    C = constraint_pieces.constraints(inputs, workers, say, "paint_stage")
    clock.lap("build_constraints")
    world = WorldFolder(folder, held=True, out=out, given=given)
    meta = world.load("world.json")
    surface = world.load("surface.json")
    C.owned = owned_cells(C)
    if not (read_mask(world, meta["surface"]["mask"]) == C.owned).all():
        say("paint after the planes: WARNING: the owned cells made again are not surface_mask.bin's")
    C.secret_pairs = secret_walks.secret_pairs(answers, {**C.rooms, **C.bridges, **C.beds})
    moved = final_plates(C, surface["plates"])
    clock.lap("owned_cells, final_plates")
    C.site_roads = site_roads.roads_into(inputs.get("sockets") or [], C.sockets, C.rooms, surface_paint.PATH_HALF)
    pieces = None
    if store_step:
        from bake.paint import paint_tiles
        pieces = paint_tiles.PaintPieces(store_step, say)
    paint = surface_paint.paint_layers(C, world.fine, workers, say, plates_of=plates_by_tile(C), pieces=pieces)
    clock.lap("paint_layers")
    if paint is None:
        entry = {"site_roads": site_roads.worn(C.site_roads)}
        if out is None:
            world.dump("world.json", merge_entry(meta, entry), indent="\t", ensure_ascii=False)
            world.flush()
        say("paint after the planes: nothing owned, no paint")
        return {"plates_moved": len(moved), "corridors_new_ends": 0, "paint": None, "entry": entry, "secrets": {}}
    written = write_paint(world, {"paint": paint["paint"], "ways": paint["ways"], "cells": paint["cells"], "stats": paint["stats"]})
    entry = {"points": written["points"], "ways": written["ways"], "written": True, "file": "paint.bin", "cells": paint["cells"], "stats": paint["stats"],
             "site_roads": site_roads.worn(C.site_roads)}
    if out is None:
        merge_entry(meta, entry)
        world.dump("world.json", meta, indent="\t", ensure_ascii=False)
    clock.lap("write_paint")
    rows = corridor_rows(C)
    new_ends = final_corridors(C, world, rows)
    clock.lap("final_corridors")
    world.write_bytes("corridors.bin", zlib.compress(json.dumps(rows, separators=(",", ":")).encode(), 9))
    names = world.flush()
    clock.lap("write")
    say(clock.line("paint_stage"))
    say("paint after the planes: %d plates moved by the planes stage, paint over %s cells, %d walks' ends at the final floors, in %.0fs; written once: %s" % (
        len(moved), paint["cells"], new_ends, time.time() - t0, ", ".join(names)))
    return {"plates_moved": len(moved), "corridors_new_ends": new_ends, "paint": paint["stats"], "entry": entry,
            "secrets": {pair: secret_walks.pack(patch, C.secret_pairs[pair]) for pair, patch in paint["secrets"].items()}}


def release(in_dir, out_dir, stage, say=log):
    """Release step 7p: the surface's inputs from the piece store (put by the world bake), the world read from `in_dir`, paint.bin,
    paint_ways.bin and corridors.bin written into `out_dir`, world.json and surface.json from the piece store (world_io.given_of()), its fields put back as a piece
    (paint_files.put_entry())."""
    from bake.shared.store import Store, store_path
    from bake.shared import world_io
    from bake.surface import constraint_pieces
    path = store_path()
    constraint_pieces.announce({"store": path})
    store = Store(path, create=False)
    try:
        inputs = constraint_pieces.inputs_of(store.reader(), stage)
        answers = secret_walks.answers_of(store.reader())
    finally:
        store.close()
    report = run(in_dir, inputs, answers, say=say, store_step="paint." + stage, out=out_dir, given=world_io.stored_given(stage, (world_io.META, world_io.SURFACE)))
    store = Store(path)
    try:
        put_entry(store, stage, report["entry"])
        secret_walks.put(store, report["secrets"], "paint." + stage)
    finally:
        store.close()
    return report


def stored_answers():
    from bake.shared.store import Store, store_path
    store = Store(store_path(), create=False)
    try:
        return secret_walks.answers_of(store.reader())
    finally:
        store.close()


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world", nargs="?", help="a world folder read and written in place, with --inputs")
    ap.add_argument("--inputs", help="the surface's inputs the bake pickled (--surface-dump)")
    ap.add_argument("--in", dest="in_dir", help="release step 7p: the step's in/ folder (the surface's inputs from the piece store)")
    ap.add_argument("--out", help="release step 7p: the step's out/ folder")
    ap.add_argument("--stage", default="world", help="release step 7p: the bake stage whose pieces it reads and writes")
    a = ap.parse_args(argv)
    if a.in_dir:
        if not a.out or a.world or a.inputs:
            ap.error("--in goes with --out, without WORLD or --inputs")
        release(a.in_dir, a.out, a.stage)
        return 0
    if not (a.world and a.inputs):
        ap.error("WORLD and --inputs, or --in and --out")
    with open(a.inputs, "rb") as handle:
        inputs = pickle.load(handle)
    run(a.world, inputs, stored_answers())
    return 0


if __name__ == "__main__":
    sys.exit(main())
