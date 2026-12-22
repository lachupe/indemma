#!/usr/bin/env python3
"""The rehearsal bake, first cut."""
from __future__ import annotations

import argparse
import contextlib
import json
import os
import resource
import subprocess
import sys
import time

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, PROJECT)

LEFT_OUT = {"8g": "", "8f": "", "8t": "", "8tp": "", "8te": "", "9": "", "10": "", "11": "", "12": ""}


def environment(folder, name):
    held = {key: value for key, value in os.environ.items() if not key.startswith(("PF_", "MUME_", "INDEMMA_", "BAKE_"))}
    own = os.path.join(folder, name)
    held.update(MUME_STORAGE=os.path.join(own, "storage"), MUME_BAKE_STORE=os.path.join(own, "store", "pieces.sqlite"),
                MUME_BAKE_RUNS=os.path.join(own, "runs"), MUME_CACHE=os.path.join(folder, "cache"), MUME_STORE_REPO=os.path.join(folder, "store"),
                BAKE_LOCK=os.path.join(own, "bake.lock"), BAKE_LOCK_HELD="1", BAKE_POOL_PEAKS=os.path.join(own, "peaks.json"), BAKE_WORKERS="1", BAKE_JOBS="1", BAKE_PIECE_WORKERS="1",
                GIT_CEILING_DIRECTORIES=folder, MUME_MACHINE_CONF=os.path.join(folder, "machine.conf"), SCRATCH=os.path.join(own, "scratch"),
                TMPDIR=os.path.join(own, "scratch"), PYTHONHASHSEED="0", MUME_MAP=os.path.join(folder, "checkout", "data", "map"))
    for path in ("storage", "store", "runs", "scratch"):
        os.makedirs(os.path.join(own, path), exist_ok=True)
    os.makedirs(os.path.join(folder, "cache"), exist_ok=True)
    return held


def inside(folder, env, command, **popen):
    argv = ["bwrap", "--die-with-parent", "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc", "--bind", folder, folder, "--chdir", os.path.join(folder, "checkout"), "--", *command]
    return subprocess.run(argv, env=env, **popen)


def steps(work, start=None, stop=None):
    from bake import step_folders
    from bake.shared import code_ran, paths
    print("store", paths.bake_store(), "storage", paths.storage(), "cache", paths.cache(create=False), "runs", paths.bake_runs(), "arda", paths.arda(), "map", paths.map_path(), "scratch", paths.scratch(), "common", repr(paths.common_dir()), flush=True)
    map_path = paths.map_path()
    commands = step_folders.release_commands(work, map_path)
    step_folders._begin(work, map_path)
    tags = step_folders.order()
    with code_ran.source_cache(work):
        for tag in tags[tags.index(start) if start else 0:tags.index(stop) + 1 if stop else None]:
            if tag in LEFT_OUT:
                continue
            began = time.time()
            code = step_folders.run(tag, work, commands[tag])
            print("== step %s: exit %d in %.1f s, largest process so far %d MB" % (tag, code, time.time() - began, resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss >> 10), flush=True)
            if code:
                subprocess.run(["tail", "-n", "30", os.path.join(work, tag, "step.log")])
                return code
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("what")
    parser.add_argument("folder")
    parser.add_argument("--name", default="kept")
    parser.add_argument("--work", default="work1")
    parser.add_argument("--from", dest="start")
    parser.add_argument("--to")
    a = parser.parse_args(argv)
    folder = os.path.abspath(a.folder)
    if a.what == "make":
        from tools import rehearsal_world
        os.makedirs(folder)
        store = rehearsal_world.make(os.path.join(folder, "checkout"))
        rehearsal_world.lay_map(os.path.join(folder, "checkout"), rehearsal_world.World())
        print(store)
        return 0
    if a.what == "run":
        env = environment(folder, a.name)
        extra = (["--from=" + a.start] if a.start else []) + (["--to=" + a.to] if a.to else [])
        return inside(folder, env, [sys.executable, "tools/rehearsal.py", "steps", folder, "--name=" + a.name, "--work=" + a.work, *extra]).returncode
    return steps(os.path.join(folder, a.name, a.work), a.start, a.to)


if __name__ == "__main__":
    sys.exit(main())
