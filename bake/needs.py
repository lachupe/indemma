#!/usr/bin/env python3
"""NEEDS BAKE, the one answer: whether a bake folder (default data/world) is the bake of this tree.

    python3 -m bake.needs [DIR] [--map M] [--json]      exit 0 fresh, 1 a bake is needed, 2 no manifest.json
    python3 -m bake.needs --beyond-pending [--map M]   exit 0 when every difference is a deferred one (PENDING), 1 when not
    python3 -m bake.needs --wakes=STEP [DIR] [--map M]  every file whose change wakes STEP, one a line (a folder with its trailing slash); exit 2 no manifest.json, 3 no record of STEP
    python3 -m bake.needs --defer [--map M]            record every difference as deferred: the next bake makes them (tools/land.sh --defer-bake)

The folder's manifest.json (bake/bake_inputs.py write()) records the inputs' sums, the knobs and, for the release's, the record of the
code it ran and the data it read of every step that makes a part of it, no verify step's (ADR 0355); each step is checked as its done.json is (bake/step_folders.py moved_parts()),
but not every moved file asks for a bake (asks_for_bake(), why_asked()),
the interpreter unit left out (the machine that asks need not be the one that baked), and a step without a record is new. Every
difference names the steps it wakes. Every step runs in every release and replays what did not move from the piece store, so the answer is a
list of (step, why), never a stage to start from.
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
PENDING = os.path.join(PROJECT, "data", "world", "bake_pending.json")
PINNED_KNOBS = manifest.RUN_KNOBS + ("PYTHONHASHSEED",)


def record(world):
    path = os.path.join(world, "manifest.json")
    if not os.path.exists(path):
        return None
    with open(path) as handle:
        return json.load(handle)


def now(map_path=None, project=PROJECT):
    return {"inputs": bake_inputs.input_sums(bake_inputs.source_arguments(map_path), project), "knobs": manifest.knobs()}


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


OUTSIDE = ("native/", "tests/", "project.godot", "run.sh")


def asks_for_bake(name):
    """Whether a moved code file alone asks for a bake: the bake's own (bake/), the game's GDScript a step runs (src/) and the
    engine. native/, project.godot and run.sh do not (the user, 2026-12-27, BAKE.234). The steps' own records still hold them, so
    the next bake makes again what they changed."""
    return name.startswith(("bake/", "src/")) or name == "godot engine"


def path_asks_for_bake(path):
    """The same for a changed path of the tree, before any bake: not native/, the tests or the two launch files."""
    return not path.startswith(OUTSIDE)


def asset_came_or_went(name, held, project=PROJECT):
    """Whether asset `name`, read by the step whose record is `held`, appeared or disappeared since: an edit in place asks for no
    bake, one added or removed that the bake refers to does (the user, 2026-12-27, BAKE.234)."""
    there = os.path.exists(os.path.join(project, name))
    seen = [sha for _kind, path, sha in held.get("reads") or () if path == name]
    seen += [sha for path, sha in (held.get("data") or {}).items() if path == name]
    return not seen or any(there == (sha in ("none", "missing")) for sha in seen)


def why_asked(tag, held):
    """"" when nothing that asks for a bake moved in step `tag` since `held`, else why (bake/step_folders.py moved_parts()). Data and
    read files ask, but an asset only when it came or went, and no test's file or script outside bake/ recorded among them."""
    from bake import step_folders
    for what, names in step_folders.moved_parts(tag, held, machine=False):
        if what == "its code changed":
            names = [name for name in names if asks_for_bake(name)]
        else:
            names = [name for name in names if name.startswith("bake/") or
                     not (name.startswith("tests/") or name.endswith((".gd", ".py")))]
            names = [name for name in names if not name.startswith("assets/") or asset_came_or_went(name, held)]
        if names:
            more = " and %d more" % (len(names) - 4) if len(names) > 4 else ""
            return "%s: %s%s" % (what, ", ".join(names[:4]), more)
    return ""


def code_differences(old):
    """[(step, why)] of the release steps whose record in bake record `old` no longer holds in what asks for a bake (why_asked()); a
    step it holds no record of is new."""
    from bake import step_folders
    found = []
    for tag in step_folders.recorded_steps():
        held = (old.get("code") or {}).get(tag)
        why = why_asked(tag, held) if isinstance(held, dict) else "new"
        if why:
            found.append((tag, why))
    return found


def differences(old, new):
    """[(step, why)] of the inputs and knobs that differ from bake record `old` to the tree's record `new`; a keyed table read in parts
    (bake_inputs.VIEWED) is no such input: each step's record holds the parts it read (code_differences())."""
    found = []
    recorded = old.get("inputs") or {}
    for name, value in sorted(new["inputs"].items()):
        if name in bake_inputs.VIEWED:
            continue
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
    return code_differences(old) + differences(old, now(map_path, project))


def waking_files(step, project=PROJECT, world=None, map_path=None):
    """Every file whose change wakes `step` against the bake of `world` (default the project's data/world), whatever part of its record moved
    (step_folders.moved_parts()), a folder's with its trailing slash. None when the world has no manifest or the manifest holds no record of `step`."""
    from bake import step_folders
    old = record(world or os.path.join(project, "data", "world"))
    held = (old.get("code") or {}).get(step) if old else None
    if not isinstance(held, dict):
        return None
    return sorted({name for _what, names in step_folders.moved_parts(step, held, machine=False) for name in names})


def pending(path=PENDING):
    """[(step, why)] landed without their bake (tools/land.sh --defer-bake): the next landing that bakes makes them and removes the file."""
    if not os.path.exists(path):
        return []
    with open(path) as handle:
        return [tuple(pair) for pair in json.load(handle)["pending"]]


def beyond_pending(found, path=PENDING):
    held = set(pending(path))
    return [pair for pair in found if tuple(pair) not in held]


def defer(found, path=PENDING):
    rows = sorted(set(pending(path)) | {tuple(pair) for pair in found})
    with open(path, "w") as handle:
        json.dump({"pending": [list(pair) for pair in rows]}, handle, indent=1)
        handle.write("\n")
    return rows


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
    parser.add_argument("--wakes", metavar="STEP", default=None)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--beyond-pending", action="store_true")
    mode.add_argument("--defer", action="store_true")
    args = parser.parse_args(argv)
    if args.wakes:
        files = waking_files(args.wakes, world=args.world, map_path=args.map)
        if files is None:
            return 2 if record(args.world) is None else 3
        print("\n".join(files))
        return 0
    found = needs_bake(world=args.world, map_path=args.map)
    if found is not None and (args.beyond_pending or args.defer):
        if args.defer:
            rows = defer(found)
            print("bake deferred: %d differences wait for the next bake (%s)" % (len(rows), os.path.relpath(PENDING, PROJECT)))
            return 0
        left = beyond_pending(found)
        print(line(args.world, left) if left else "bake pending (deferred): %s" % "; ".join("%s %s" % pair for pair in found))
        return 1 if left else 0
    shown = os.path.relpath(args.world, PROJECT) if os.path.isabs(args.world) else args.world
    if args.json:
        print(json.dumps({"world": shown, "fresh": found == [], "needs": [list(pair) for pair in (found or [])],
                          "manifest": found is not None}, indent=1))
    else:
        print(line(shown, found))
    return 2 if found is None else 0 if not found else 1


if __name__ == "__main__":
    sys.exit(main())
