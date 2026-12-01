#!/usr/bin/env python3
"""The land checks on every snapshot of a bake run, and the first stage where each starts failing (agent-efficiency plan C, FEAT.94).

    python3 bake/stage_bisect.py                       # the newest run (world_bake.py --snapshots)
    python3 bake/stage_bisect.py RUN --checks=pits,doors
    python3 bake/stage_bisect.py RUN --at=planes.pits  # one snapshot only
    python3 bake/stage_bisect.py RUN --json

The checks are verify's land parts (bake/verify.py verify_fine()): pits (bake/pits.py, no unsaid hollow or ringed stand), doors (each
portal threshold at its room's floor: doors under land), plates (a plate's floor exact at its centre), floors (stamped cores flat),
statements (the hand's statements hold), and banks (the water rooms' sheets ending on a cell line, a share; a failure only above
--banks-max). Each snapshot with a fine grid is laid into a scratch folder beside the metadata it belongs to (the write snapshot's
world/ up to the write stage, the run's --out after it: the planes stage rewrites surface.json and heights.json in place) and read
back as --verify reads a bake; the coarse snapshots (fit, solve, land) have no fine grid and are listed as such.

A check failing on the last snapshot is placed at the first snapshot of its last unbroken run of failures: "pits: appears at
planes.tiles (after fine_field)". Exit 0 when every check passes on the last snapshot, 1 when one fails, 2 on a usage error.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
if PROJECT not in sys.path:
    sys.path.insert(0, PROJECT)

from bake import paths as store_paths  # noqa: E402
from bake import snapshots  # noqa: E402

CHECKS = ("pits", "doors", "plates", "floors", "statements", "banks")


def run_out(run):
    """The --out of the run's command line (world_bake.py's default: data/world)."""
    argv = run.record["argv"]
    for index, token in enumerate(argv):
        if token == "--out" and index + 1 < len(argv):
            return argv[index + 1]
        if token.startswith("--out="):
            return token.split("=", 1)[1]
    from bake.common import PROJECT
    return os.path.join(PROJECT, "data", "world")


def meta_for(run, entries, index, final):
    """The folder of metadata (world.json, heights.json, surface.json, water.bin ...) that snapshot `index` is read against."""
    names = [entry["name"] for entry in entries]
    write_at = names.index("write") if "write" in names else None
    if write_at is not None and index <= write_at:
        folder = os.path.join(run.path, entries[write_at]["folder"], "world")
        if os.path.isdir(folder):
            return folder
    return final


def lay(meta, fine, into):
    """A world folder at `into`: `meta`'s files linked, the fine grid `fine` and height.bin derived from it written, world.json told so."""
    from bake.world_io import WorldFolder
    os.makedirs(into, exist_ok=True)
    for name in os.listdir(meta):
        if name not in ("height_fine.bin", "height.bin", "world.json"):
            os.symlink(os.path.join(os.path.abspath(meta), name), os.path.join(into, name))
    with open(os.path.join(meta, "world.json")) as handle:
        world = json.load(handle)
    world["height_fine"].update({"codec": "zstd", "width": int(fine.shape[1]), "height": int(fine.shape[0])})
    folder = WorldFolder(into)
    folder.put_fine(fine, world)                    # the grid, height.bin and world.json's names of both, as the planes stage writes them
    folder.dump("world.json", world)


def checks_of(folder, banks_max=None):
    """{check: {"ok", "count", "line"}} of the records verify_fine() returns for a world folder (its land checks, by `check`; banks also
    "share", failing only above `banks_max`)."""
    from bake.verify import verify_fine
    found = {}
    for record in verify_fine(folder, quiet=True):
        check = record["check"]
        if check not in CHECKS:
            continue
        row = {"ok": record["ok"], "count": record["count"], "line": record["line"][:240]}
        if check == "banks":
            row.update(share=record["share"], ok=banks_max is None or record["share"] <= banks_max)
        found[check] = row
    return found


def bisect(rows, checks):
    """{check: verdict} from [(name, {check: result} or None)] in order."""
    verdicts = {}
    measured = [(name, result) for name, result in rows if result is not None]
    for check in checks:
        series = [(name, result.get(check)) for name, result in measured if result.get(check) is not None]
        if not series:
            verdicts[check] = {"verdict": "not measured"}
            continue
        if series[-1][1]["ok"]:
            verdicts[check] = {"verdict": "passes", "at_the_end": series[-1][0]}
            continue
        start = len(series) - 1
        while start > 0 and not series[start - 1][1]["ok"]:
            start -= 1
        verdicts[check] = {"verdict": "fails", "appears_at": series[start][0],
                           "after": series[start - 1][0] if start > 0 else None,
                           "first_measured": start == 0, "count_at_the_end": series[-1][1].get("count")}
    return verdicts


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("run", nargs="?", default=None, help="a run folder (default: the newest under %s)" % snapshots.runs_root())
    parser.add_argument("--checks", default=",".join(CHECKS), help="the checks, with commas (default: %s)" % ",".join(CHECKS))
    parser.add_argument("--at", default=None, metavar="NAME", help="only this snapshot (a stage, or stage.point)")
    parser.add_argument("--world", default=None, metavar="DIR", help="the final world folder (default: the run's --out)")
    parser.add_argument("--banks-max", type=float, default=None, metavar="PCT", help="banks fail above this share (default: report only)")
    parser.add_argument("--json", action="store_true", help="the table and the verdicts as JSON")
    args = parser.parse_args(argv)
    path = args.run or (snapshots.runs() or [None])[-1]
    if not path or not os.path.exists(os.path.join(path, "run.json")):
        print("no snapshot run%s (bake with world_bake.py --snapshots)" % (" at " + path if path else ""), file=sys.stderr)
        return 2
    run = snapshots.Run.open(path)
    checks = [c for c in args.checks.split(",") if c]
    unknown = [c for c in checks if c not in CHECKS]
    if unknown:
        print("unknown checks %s (known: %s)" % (unknown, ", ".join(CHECKS)), file=sys.stderr)
        return 2
    final = args.world or run_out(run)
    entries = run.record["snapshots"]
    if args.at and args.at not in [e["name"] for e in entries]:
        print("no snapshot %s in %s: %s" % (args.at, path, ", ".join(e["name"] for e in entries)), file=sys.stderr)
        return 2
    rows = []
    scratch = store_paths.scratch_dir("stage-bisect-")
    try:
        for index, entry in enumerate(entries):
            if args.at and entry["name"] != args.at:
                continue
            field = os.path.join(path, entry["folder"], "height.npz")
            fine = None
            if os.path.exists(field):
                with np.load(field) as data:
                    fine = data["fine"] if "fine" in data else None
            if fine is None:
                rows.append((entry["name"], None))
                continue
            meta = meta_for(run, entries, index, final)
            if not os.path.exists(os.path.join(meta, "world.json")):
                rows.append((entry["name"], None))
                continue
            into = os.path.join(scratch, entry["folder"])
            lay(meta, fine, into)
            found = checks_of(into, args.banks_max)
            rows.append((entry["name"], {c: found[c] for c in checks if c in found}))
            shutil.rmtree(into, ignore_errors=True)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    verdicts = bisect(rows, checks)
    if args.json:
        print(json.dumps({"run": path, "checks": checks, "rows": [{"snapshot": n, "checks": r} for n, r in rows], "verdicts": verdicts},
                         indent=1))
    else:
        width = max([len(n) for n, _ in rows] + [8])
        print("%-*s  %s" % (width, "snapshot", "  ".join("%-10s" % c for c in checks)))
        for name, result in rows:
            if result is None:
                print("%-*s  (no fine grid)" % (width, name))
                continue
            cells = []
            for c in checks:
                r = result.get(c)
                cells.append("%-10s" % ("-" if r is None else ("ok" if r["ok"] else "FAIL") + (
                    "" if r.get("count") is None else " %s" % (("%.1f%%" % r["share"]) if c == "banks" else r["count"]))))
            print("%-*s  %s" % (width, name, "  ".join(cells)))
        for check, v in verdicts.items():
            if v["verdict"] == "fails":
                print("%s: fails at the end (%s); appears at %s%s" % (
                    check, v["count_at_the_end"], v["appears_at"], " (the first snapshot measured)" if v["first_measured"] else
                    " (after %s)" % v["after"]))
            else:
                print("%s: %s" % (check, v["verdict"]))
    return 1 if any(v["verdict"] == "fails" for v in verdicts.values()) else 0


if __name__ == "__main__":
    sys.exit(main())
