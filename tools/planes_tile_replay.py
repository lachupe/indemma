#!/usr/bin/env python3
"""One planes tile solved again from a bake's snapshot, its region's arrays dumped after every step (FEAT.226 round 5).

    python3 tools/planes_tile_replay.py RUN INPUTS --cells=X0,X1,Y0,Y1 --dump=DIR [--readings=FILE] [--steps=a,b]

RUN is a snapshot run of a land bake (a release's scratch folder runs/<stamp>-release-land, kept by hand); its `write` snapshot (the world
before the planes stage) is copied into a scratch folder and the planes stage (tools/planes_faces_stage.py run()) runs there over the
one block --cells (a planes tile's cells, as planes_faces_stage.tiles_of() cuts them: a kept tile's file name tile_X0_X1_Y0_Y1.pkl),
the surface's INPUTS (the bake's surface_inputs.pkl). After each step of bake/planes/planes_region.py (STEPS), the region context's numpy
arrays of the window are written to DIR/NN-step.npz (--steps: only these), with DIR/fields.json (the window, the face pairs, the
rooms' planes). The copy is removed after; the bake's folders are only read. Read the arrays with numpy (rows: the window's from
`win` j0, columns from i0)."""
import argparse
import json
import os
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("run")
    ap.add_argument("inputs")
    ap.add_argument("--cells", required=True)
    ap.add_argument("--dump", required=True)
    ap.add_argument("--readings", default=None, choices=("store", "off"))
    ap.add_argument("--steps", default=None)
    args = ap.parse_args(argv)
    os.environ["PYTHONHASHSEED"] = "0"
    os.environ.setdefault("OMP_NUM_THREADS", "1")
    os.environ["BAKE_JOBS"] = "1"                   # the tile in this process: the step hook below sees it
    import numpy as np
    from bake.planes import planes_region
    from bake.shared import paths as store_paths
    import planes_faces_stage
    run = json.load(open(os.path.join(args.run, "run.json")))
    world_src = [os.path.join(args.run, s["folder"], "world") for s in run["snapshots"] if s["name"] == "write"]
    if not world_src or not os.path.isdir(world_src[0]):
        raise SystemExit("planes_tile_replay.py: no `write` snapshot world in %s" % args.run)
    argv0 = run["argv"]
    map_path = argv0[argv0.index("--map") + 1]
    raw_readings = args.readings
    if raw_readings is None:
        if "--readings" in argv0:
            raw_readings = argv0[argv0.index("--readings") + 1]
        else:
            eq = [w.split("=", 1)[1] for w in argv0 if w.startswith("--readings=")]
            raw_readings = eq[-1] if eq else "store"
    readings = "off" if raw_readings == "off" else "store"
    cells = tuple(int(v) for v in args.cells.split(","))
    wanted = set(args.steps.split(",")) if args.steps else None
    os.makedirs(args.dump, exist_ok=True)

    def hooked(step, n):
        def call(ctx):
            step(ctx)
            if wanted is not None and step.__name__.replace("_step", "") not in wanted:
                return
            arrays = {k: v for k, v in vars(ctx).items() if isinstance(v, np.ndarray) and v.ndim >= 2 and v.shape[:2] == (ctx.H, ctx.W)}
            np.savez_compressed(os.path.join(args.dump, "%02d-%s.npz" % (n, step.__name__.replace("_step", ""))), **arrays)
            if step.__name__ == "face_bands_step":
                with open(os.path.join(args.dump, "fields.json"), "w") as handle:
                    json.dump({"win": [int(v) for v in ctx.win], "cells": list(cells),
                               "face_pairs": {"%s-%s" % k: {a: b for a, b in rec.items() if not a.startswith("_")} for k, rec in ctx.face_pairs.items()},
                               "planes": {i: [float(x) for x in p] for i, p in ctx.planes.items()},
                               "plate_index": {i: int(k) for i, k in ctx.C.plate_index.items()}}, handle, indent=1, default=str)
        call.__name__ = step.__name__
        return call
    planes_region.STEPS = tuple(hooked(s, n) for n, s in enumerate(planes_region.STEPS))
    scratch = tempfile.mkdtemp(prefix="tile-replay-", dir=store_paths.scratch())
    try:
        world = os.path.join(scratch, "world")
        shutil.copytree(world_src[0], world)
        rep = planes_faces_stage.run(world, args.inputs, map_path, cells, cells[1] - cells[0] + 1, readings=readings,
                                     people=argv0[argv0.index("--people") + 1], front_stairs=argv0[argv0.index("--front-stairs") + 1])
        print("planes_tile_replay: tiles %s, failed %s; arrays in %s" % (len(rep.get("tiles", [])), rep.get("failed"), args.dump))
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


if __name__ == "__main__":
    main()
