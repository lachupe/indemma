#!/usr/bin/env python3
"""NEEDS BAKE, the one answer: whether a bake folder (default data/world) is the bake of this tree.

    python3 -m bake.needs [DIR] [--map M] [--json]      exit 0 fresh, 1 a bake is needed, 2 no manifest.json

The folder's manifest.json (bake/bake_inputs.py write()) records the code key of every step, the inputs' sums and the knobs; the tree's
are computed the same way and every difference names the steps it wakes. Every step runs in every release and replays what did not
move from the piece store, so the answer is a list of (step, why), never a stage to start from.
"""
from __future__ import annotations

import argparse
import json
import os
import sys

from bake.shared import manifest
from bake import bake_inputs

PROJECT = manifest.PROJECT

HELD_ARGUMENTS = ("map",)
PINNED_KNOBS = manifest.RUN_KNOBS + ("PYTHONHASHSEED",)


def record(world):
    path = os.path.join(world, "manifest.json")
    if not os.path.exists(path):
        return None
    with open(path) as handle:
        return json.load(handle)


def now(map_path=None, project=PROJECT):
    from bake.shared import paths
    arguments = {"map": map_path or paths.map_path()}
    return {"inputs": bake_inputs.input_sums(arguments, project), "code": manifest.code_keys(), "code_files": manifest.code_file_sums(),
            "knobs": manifest.knobs()}


def _held(name, recorded):
    return name in recorded and (not name.startswith("arg:") or name[4:] in HELD_ARGUMENTS)


def readers(name):
    """The steps that read input `name`."""
    if name == "arg:map":
        return ["every step"]
    from bake.inputs import folk
    steps = ["world"]
    if name in folk.INPUTS:
        steps.insert(0, "people")
    return steps


def _shown(files):
    shown = [os.path.relpath(f, PROJECT) if os.path.isabs(f) else f for f in files]
    return ", ".join(shown[:4]) + (" and %d more" % (len(shown) - 4) if len(shown) > 4 else "")


def differences(old, new):
    """[(step, why)] of what differs from bake record `old` to the tree's record `new`. A step whose key differs while every file
    it holds has the same sum differs only by the Python or numpy version of the machine: no difference. A file the step no longer holds
    (it left the step's reach while no file it holds changed) is no difference: the code that runs is the same."""
    found = []
    for step, value in sorted(new["code"].items()):
        if (old.get("code") or {}).get(step) == value:
            continue
        before, after = (old.get("code_files") or {}).get(step), (new.get("code_files") or {}).get(step)
        if before is not None and after is not None:
            files = sorted(f for f in after if before.get(f) != after[f])
            if files:
                found.append((step, "code: %s" % _shown(files)))
        else:
            found.append((step, "code"))
    recorded = old.get("inputs") or {}
    for name, value in sorted(new["inputs"].items()):
        if _held(name, recorded) and recorded[name] != value:
            found += [(step, "input %s" % name) for step in readers(name)]
    old_knobs, new_knobs = old.get("knobs") or {}, new.get("knobs") or {}
    for name in sorted(set(old_knobs) | set(new_knobs)):
        if name not in PINNED_KNOBS and old_knobs.get(name) != new_knobs.get(name):
            found.append(("world", "knob %s" % name))
    return found


def needs_bake(project=PROJECT, world=None, map_path=None):
    """[(step, why)] the bake of `world` (default the project's data/world) differs from this tree in; None when it has no manifest."""
    old = record(world or os.path.join(project, "data", "world"))
    if old is None:
        return None
    return differences(old, now(map_path, project))


def line(world, found):
    if found is None:
        return "bake %s: no manifest.json: a bake is needed" % world
    if not found:
        return "bake %s: fresh" % world
    steps = sorted({step for step, _why in found})
    return "bake %s: needs a bake (%s): %s" % (world, ", ".join(steps), "; ".join("%s %s" % pair for pair in found))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("world", nargs="?", default=os.path.join(PROJECT, "data", "world"))
    parser.add_argument("--map", default=None)
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args(argv)
    found = needs_bake(world=args.world, map_path=args.map)
    shown = os.path.relpath(args.world, PROJECT) if os.path.isabs(args.world) else args.world
    if args.json:
        print(json.dumps({"world": shown, "fresh": found == [], "needs": [list(pair) for pair in (found or [])],
                          "manifest": found is not None}, indent=1))
    else:
        print(line(shown, found))
    return 2 if found is None else 0 if not found else 1


if __name__ == "__main__":
    sys.exit(main())
