#!/usr/bin/env python3
"""The planes stage's seed identity (FIX.365): the land code gives the same bytes under any string hash seed.

    python3 tools/planes_seed_identity.py RUN [--cells=X0,X1,Y0,Y1 ...] [--seeds=0,1] [--keep=DIR]

RUN is a snapshot run of a land bake (bake/release.sh keeps it: <trial>/runs/<stamp>-release-land). For each block of --cells (a planes
tile's cells or a block of them, as planes_faces_stage.tiles_of() cuts them; default one block of four tiles) and each seed of --seeds,
a child process with that PYTHONHASHSEED copies the run's `write` world into a scratch folder, runs the planes stage
(tools/planes_faces_stage.py run(): the room planes, the tiles, massifs, word cliffs, the join, beds, pits, banks, mouths) over the block
on the run's surface inputs (its `fine_field` snapshot's surface_inputs.pkl), and keeps the sha256 of every file the stage wrote. Then
it compares the seeds: exit 0 when every file is the same, 1 naming each file that differs (planes_faces.json is compared without its
timings). The bake's folders are only read; one process at a time, one core, about 5 GB and 5 minutes a block of four tiles.

Measured 2026-12-03 on the release of that day: seeds 0, 1 and 2 over 134..203 x -118..-49, seeds 0 and 3 over 29..98 x -83..-14 and
449..518 x -188..-119 (12 of 64 tiles): the same bytes. The planes stage's PYTHONHASHSEED pin can go once a bake without it is accepted
(FIX.365's acceptance)."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DEFAULT_CELLS = "134,203,-118,-49"
TIMINGS = ("seconds", "timing")


def digest_folder(folder):
    out = {}
    for root, _, files in os.walk(folder):
        for name in files:
            path = os.path.join(root, name)
            with open(path, "rb") as handle:
                out[os.path.relpath(path, folder)] = hashlib.sha256(handle.read()).hexdigest()
    return out


def child(run_dir, cells, out):
    """In the child (its PYTHONHASHSEED set by the parent): the stage over `cells`, the written files' digests and the report to `out`."""
    sys.path[:0] = [ROOT, HERE]
    os.environ["BAKE_JOBS"] = "1"
    os.environ.setdefault("OMP_NUM_THREADS", "1")
    os.environ.pop("MUME_CONSTRAINTS_DIR", None)        # (bake/constraints_cache.py: nothing kept beside the run)
    from bake.shared import paths as store_paths
    import planes_faces_stage
    run = json.load(open(os.path.join(run_dir, "run.json")))
    folders = {s["name"]: os.path.join(run_dir, s["folder"]) for s in run["snapshots"]}
    argv = run["argv"]
    scratch = tempfile.mkdtemp(prefix="seed-identity-", dir=store_paths.scratch())
    try:
        world = os.path.join(scratch, "world")
        shutil.copytree(os.path.join(folders["write"], "world"), world)
        before = digest_folder(world)
        planes_faces_stage.run(world, os.path.join(folders["fine_field"], "surface_inputs.pkl"), argv[argv.index("--map") + 1], cells,
                               cells[1] - cells[0] + 1 if cells[1] - cells[0] < 35 else 35)
        after = digest_folder(world)
        with open(os.path.join(world, "planes_faces.json"), encoding="utf-8") as handle:
            report = json.load(handle)
        with open(out, "w", encoding="utf-8") as handle:
            json.dump({"changed": {k: v for k, v in after.items() if before.get(k) != v}, "report": report}, handle)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)


def without_timings(value):
    if isinstance(value, dict):
        return {k: without_timings(v) for k, v in value.items() if not any(t in k for t in TIMINGS)}
    if isinstance(value, list):
        return [without_timings(v) for v in value]
    return value


def differing(a, b):
    """The files of two seeds' results that differ (planes_faces.json by its content less its timings)."""
    names = set(a["changed"]) | set(b["changed"])
    out = sorted(k for k in names if a["changed"].get(k) != b["changed"].get(k) and k != "planes_faces.json")
    if without_timings(a["report"]) != without_timings(b["report"]):
        out.append("planes_faces.json")
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("run")
    ap.add_argument("--cells", action="append", default=None, help="X0,X1,Y0,Y1 (again for more blocks); default %s" % DEFAULT_CELLS)
    ap.add_argument("--seeds", default="0,1")
    ap.add_argument("--keep", default=None, help="a folder to keep each seed's result in (default: a scratch folder, removed)")
    ap.add_argument("--child", default=None, help=argparse.SUPPRESS)
    args = ap.parse_args(argv)
    if args.child:
        child(args.run, tuple(int(v) for v in args.cells[0].split(",")), args.child)
        return 0
    seeds = [int(s) for s in args.seeds.split(",")]
    keep = args.keep or tempfile.mkdtemp(prefix="seed-identity-")
    os.makedirs(keep, exist_ok=True)
    bad = 0
    for cells in args.cells or [DEFAULT_CELLS]:
        results = {}
        for seed in seeds:
            out = os.path.join(keep, "%s-%d.json" % (cells, seed))
            env = dict(os.environ, PYTHONHASHSEED=str(seed), PYTHONDONTWRITEBYTECODE="1")
            code = subprocess.call([sys.executable, os.path.abspath(__file__), args.run, "--cells=" + cells, "--child=" + out], env=env, cwd=ROOT)
            if code:
                print("planes_seed_identity: %s seed %d: the stage failed (exit %d)" % (cells, seed, code))
                return 2
            with open(out, encoding="utf-8") as handle:
                results[seed] = json.load(handle)
        for seed in seeds[1:]:
            diff = differing(results[seeds[0]], results[seed])
            print("planes_seed_identity: %s seeds %d and %d: %d files written, %s" % (
                cells, seeds[0], seed, len(results[seed]["changed"]), "the same" if not diff else "DIFFER: " + ", ".join(diff)))
            bad += bool(diff)
    if not args.keep:
        shutil.rmtree(keep, ignore_errors=True)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
