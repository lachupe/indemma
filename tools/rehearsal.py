#!/usr/bin/env python3
"""The rehearsal bake (FEAT.708): the release's own steps, by its own runner (bake/step_folders.py), on the made-up map of tools/rehearsal_world.py.

    python3 tools/rehearsal.py [--out=DIR] [--workers=N] [--beside=N] [--keep]    every run, then what differs; exit 0 passed, 1 a step failed or a result differs, 3 not run
    python3 tools/rehearsal.py one DIR RUN TAG [LAST] [--workers=N]  steps TAG to LAST of one run in the kept folder DIR (made when it is not there)
    python3 tools/rehearsal.py verdict DIR                           what differs in DIR

The runs, each every step of RELEASE_STEPS but the ones of LEFT_OUT, in the recipe's order:
  first    on an empty store
  again    on a copy of what `first` left, every step told to run again: it moves no piece and writes the same bytes, and the runner finds nothing to do
  edited   on a copy of what `first` left, the edited map (a room moved, an exit given a door, a room gone) as its next release
  cold     the edited map on an empty store: the same files and pieces as `edited`

Everything lies in DIR, a side for each run: a made-up checkout, a store, the caches, the scratch. bwrap binds the rest of the machine read-only and mounts
each side at the same path."""
from __future__ import annotations

import argparse
import contextlib
import hashlib
import json
import os
import resource
import shutil
import subprocess
import sys
import tempfile
import time
from typing import NamedTuple

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, PROJECT)

GODOT = "it runs Godot"
WHOLE = "it reads the files of 8f, which runs Godot"
LEFT_OUT = {
    "8g": GODOT,
    "8f": GODOT,
    "8t": GODOT + "; its pieces are made up from the map's rooms (stand_in()), for 8tp and 8te",
    "9": WHOLE + ", and the record of every step",
    "10": WHOLE + ", and step 9's manifest",
    "11": "it writes data/world",
    "12": "it pushes to the store",
}
STAND_IN = "8t"
HERE = "here"


class Run(NamedTuple):
    after: str = ""
    edited: bool = False
    forced: bool = False


RUNS = {"first": Run(), "again": Run(after="first", forced=True), "edited": Run(after="first", edited=True), "cold": Run(edited=True)}


class Known(NamedTuple):
    runs: tuple
    tag: str
    names: tuple
    why: str


POSITION = "the piece holds positions in the store's journal, which another run on the store moves"
KNOWN = (
    Known(("edited",), "3r", ("rooms.json.gz", "rooms.var", "room_fact mume:1900015", "room_encoded mume:1900015", "room_fact_reads mume:1900015"),
          "a removed room keeps its facts: wakes() in bake/rooms/transform_rooms.py answers today's rooms alone when every room is to be asked"),
    Known(("again", "edited"), "5", ("land_snapshot",), "the piece holds the command line with the work folder, and a pickle that is not the same for equal values"),
    Known(("edited",), "5", ("land_keep.stamp",), "the piece lists the files the land read, one more when it was kept from an earlier run"),
    Known(("edited",), "5", ("land_keep.surface",), "the piece holds clock readings, the files read and what changed since the run before"),
    Known(("edited",), "5", ("mountain_block",), "the piece holds two clock readings (clearance_seconds, unpit_seconds)"),
    Known(("edited",), "6e", ("edge_land.inputs",), POSITION),
    Known(("edited",), "8x", ("baked_export",), POSITION),
    Known(("again", "edited"), "8te", ("room_tiles.export",), POSITION),
    Known(("again", "edited"), "8ce", ("side_chunk.export",), POSITION),
)
OF_THE_RUN = (".code",)


class Failed(RuntimeError):
    pass


def steps():
    from bake import recipe
    return [tag for tag in recipe.RELEASE_STEPS if tag not in LEFT_OUT or tag == STAND_IN]


def environment(folder, workers):
    own = os.path.join(folder, HERE)
    held = {name: value for name, value in os.environ.items() if not name.startswith(("PF_", "MUME_", "INDEMMA_", "BAKE_", "GODOT_"))}
    held.update(MUME_STORAGE=os.path.join(own, "storage"), MUME_BAKE_STORE=os.path.join(own, "store", "pieces.sqlite"), MUME_BAKE_RUNS=os.path.join(own, "runs"),
                MUME_CACHE=os.path.join(own, "cache"), MUME_STORE_REPO=os.path.join(own, "arda"), MUME_MAP=os.path.join(own, "checkout", "data", "map"),
                MUME_MACHINE_CONF=os.path.join(own, "machine.conf"), BAKE_LOCK=os.path.join(own, "bake.lock"), BAKE_LOCK_HELD="1",
                BAKE_POOL_PEAKS=os.path.join(own, "peaks.json"), BAKE_WORKERS=str(workers), BAKE_JOBS=str(workers), BAKE_PIECE_WORKERS=str(workers),
                SCRATCH=os.path.join(own, "scratch"), TMPDIR=os.path.join(own, "scratch"), GIT_CEILING_DIRECTORIES=folder, PYTHONHASHSEED="0")
    return held


def make(folder, name):
    """The side of run `name` in `folder`: a copy of the run it comes after, else a made-up checkout with its folders."""
    from tools import rehearsal_world as world
    run, own = RUNS[name], os.path.join(folder, name)
    os.makedirs(os.path.join(folder, HERE), exist_ok=True)
    if run.after:
        shutil.copytree(os.path.join(folder, run.after), own, symlinks=True)
        return
    for part in ("storage", "store", "runs", "cache", "scratch"):
        os.makedirs(os.path.join(own, part))
    world.make(os.path.join(own, "checkout"), os.path.join(own, "arda"))
    world.lay_map(os.path.join(own, "checkout"), world.World().edited() if run.edited else world.World())


def inside(folder, side, command, workers=1, **popen):
    """`command` in the checkout of `side`, where only `folder` can be written. Each side is mounted at the same path, so that no path tells them apart."""
    shut = ["bwrap", "--die-with-parent", "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc", "--bind", folder, folder,
            "--bind", os.path.join(folder, side), os.path.join(folder, HERE), "--chdir", os.path.join(folder, HERE, "checkout"), "--"]
    return subprocess.Popen([*shut, *command], env=environment(folder, workers), text=True, stderr=subprocess.STDOUT, **popen)


def driver(folder, name, first, last, workers, **popen):
    """The steps `first` to `last` of run `name`, in a process of its own; its side is made when it is not there."""
    if not os.path.isdir(os.path.join(folder, name)):
        make(folder, name)
    return inside(folder, name, [sys.executable, "tools/rehearsal.py", "inside", folder, name, first, last], workers, **popen)


def note(folder, name, row):
    with open(os.path.join(folder, name + ".jsonl"), "a", encoding="utf-8") as handle:
        handle.write(json.dumps(row, sort_keys=True) + "\n")


def notes(folder, name):
    """{tag: the row of its last run} of run `name`."""
    path = os.path.join(folder, name + ".jsonl")
    if not os.path.isfile(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return {row["tag"]: row for row in map(json.loads, handle)}


def pieces(kinds):
    """{"kind key": sum} of every piece of `kinds` in this side's store."""
    from bake.shared import paths
    from bake.shared.store import Store
    store = Store(paths.bake_store(), create=False)
    try:
        return {"%s %s" % (kind, key): hashlib.sha256(value).hexdigest() for kind in kinds if not kind.endswith(OF_THE_RUN)
                for key, value in store.reader().all_bytes(kind).items()}
    finally:
        store.close()


def files(out):
    found = {}
    for name in sorted(os.listdir(out)) if os.path.isdir(out) else ():
        with open(os.path.join(out, name), "rb") as handle:
            found[name] = hashlib.sha256(handle.read()).hexdigest()
    return found


def stand_in(map_path):
    """What step 8t would have put: one made-up triangle of ground for every room, by its cell and words, through the step's own writer."""
    import numpy as np
    from bake.room_tiles import kinds, produce
    from bake.shared import game_file, map_seed, paths
    from bake.shared.store import Store
    made = []
    for room in map_seed.read_cached(map_path).rooms:
        x, y, z = room.coord()
        said = repr((room.items, room.id)).encode()
        corners = np.frombuffer(hashlib.sha256(said).digest()[:9], np.uint8).reshape(3, 3).astype(np.float32) / 32.0
        batch = {"key": "ground|land", "vertex": corners.tobytes(), "normal": np.tile([0.0, 1.0, 0.0], (3, 1)).astype(np.float32).tobytes(),
                 "index": np.arange(3, dtype=np.int32).tobytes()}
        record = game_file.encode({"batches": [{"part": "ground", "record": {"room": room.id}}]}, native=True)
        emit = game_file.encode({"frame": "world", "storey": z, "cell": [x, y], "batches": [batch], "record": record}, native=True)
        made.append({"id": str(room.id), "frame": "world", "storey": z, "cell": [x, y], "asks": [], "overlay": b"\1" * 8,
                     "families": {"ground": {"stamp": hashlib.sha256(said).hexdigest(), "emit": emit}}})
    store = Store(paths.bake_store())
    try:
        seen = set()
        produce.put_chunk(store, made, "made up", seen, "made up")
        produce.sweep(store, seen)
        with store.tx() as tx:
            for name in ("code", "dial"):
                tx.put(kinds.FILE, name, {"made up": "0" * 64} if name == "code" else "0" * 64, produce.STEP)
    finally:
        store.close()


def begin(folder, name):
    """The work folder of run `name`: made on its first step as a release makes one (the last good run's steps inherited), then the runner asked of an
    unedited rerun whether it has anything to do, and its steps' folders removed so that they run again."""
    from bake import step_folders
    from bake.shared import paths
    run, work = RUNS[name], os.path.join(folder, HERE, "work-" + name)
    fresh = not os.path.isdir(work)
    if fresh and run.edited and run.after:
        from tools import rehearsal_world as world
        world.lay_map(PROJECT, world.World().edited())
    with contextlib.redirect_stdout(sys.stderr):
        step_folders._begin(work, paths.map_path())
    if fresh and run.forced:
        commands = step_folders.release_commands(work, paths.map_path())
        for tag in steps():
            why = "" if tag in LEFT_OUT else step_folders.why_not(work, tag, commands[tag])
            if why:
                note(folder, "woken", {"tag": tag, "why": why})
        step_folders.forget(work, step_folders.order()[0])
    return work


def finish(folder, name, work):
    """Run `name` kept as the last good one, for the next run on its store to inherit."""
    from bake import step_folders
    kept = step_folders.keep_good(work, name)
    os.makedirs(work)
    os.rmdir(work)
    os.symlink(kept, work)


def run_steps(folder, name, first, last):
    """The steps `first` to `last` of run `name`, in its side's checkout; a row for each into <folder>/<name>.jsonl."""
    from bake import step_folders
    from bake.shared import code_ran, paths
    for where in (PROJECT, paths.bake_store(), paths.storage(), paths.cache(create=False), paths.bake_runs(), paths.scratch(), paths.map_path(), paths.arda(), step_folders.WORLD,
                  step_folders.lock_path(), paths.store_repo()):
        if not os.path.realpath(where).startswith(os.path.realpath(folder) + os.sep):
            raise Failed("%s lies outside %s" % (where, folder))
    work = begin(folder, name)
    commands = step_folders.release_commands(work, paths.map_path())
    tags = steps()
    with code_ran.source_cache(work):
        for tag in tags[tags.index(first):tags.index(last) + 1]:
            seq, began, used = step_folders._store_seq(), time.time(), cpu()
            if tag == STAND_IN:
                stand_in(paths.map_path())
                code = 0
            else:
                code = step_folders.run(tag, work, commands[tag])
            seconds, kinds = time.time() - began, step_folders.kind_writes(tag)
            row = {"tag": tag, "code": code, "seconds": round(seconds, 1), "cpu": round(cpu() - used, 1), "mb": resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss >> 10,
                   "moved": moved(seq, kinds), "files": files(os.path.join(work, tag, "out")), "pieces": {} if code else pieces(kinds)}
            note(folder, name, row)
            print("%s: step %s: exit %d, %.1f s" % (name, tag, code, seconds), flush=True)
            if code:
                raise Failed("run `%s`, step %s stopped (exit %d):\n%s" % (name, tag, code, tail(os.path.join(work, tag, step_folders.LOG))))
    if last == tags[-1] and name in {run.after for run in RUNS.values()}:
        finish(folder, name, work)


def cpu():
    used = resource.getrusage(resource.RUSAGE_CHILDREN)
    return used.ru_utime + used.ru_stime


def moved(seq, kinds):
    """The pieces of `kinds` the store's journal holds since `seq`, as "kind key"."""
    from bake.shared import paths
    from bake.shared.store import Store
    store = Store(paths.bake_store(), create=False)
    try:
        return sorted({"%s %s" % (kind, key) for kind, key in store.db.execute("SELECT kind, key FROM journal WHERE seq>?", (seq,))
                       if kind in kinds and not kind.endswith(OF_THE_RUN)})
    finally:
        store.close()


def tail(path, lines=25):
    if not os.path.isfile(path):
        return "  no log at %s" % path
    with open(path, encoding="utf-8", errors="replace") as handle:
        return "".join("  " + line for line in handle.readlines()[-lines:])


def unlike(a, b):
    return sorted(name for name in set(a) | set(b) if a.get(name) != b.get(name))


def differences(folder):
    """[(run, tag, name)] where a rerun moved a piece or wrote another file, and where the edited run is not the cold one."""
    first, again, edited, cold = (notes(folder, name) for name in RUNS)
    found = []
    for tag in steps():
        if tag in first and tag in again:
            found += [("again", tag, name) for name in sorted(set(again[tag]["moved"]) | set(unlike(first[tag]["files"], again[tag]["files"])))]
        if tag in edited and tag in cold:
            found += [("edited", tag, name) for part in ("files", "pieces") for name in unlike(edited[tag][part], cold[tag][part])]
    return found + [("again", tag, "the runner: " + row["why"]) for tag, row in notes(folder, "woken").items()]


def known(found, rows=KNOWN):
    """({(known row, run, name of the row): the differences it holds}, [the differences no row holds])."""
    held, new = {}, []
    for run, tag, name in found:
        at = next(((row, run, said) for row in rows if run in row.runs and tag == row.tag for said in row.names if name == said or name.startswith(said + " ")), None)
        if at:
            held.setdefault(at, []).append(name)
        else:
            new.append((run, tag, name))
    return held, new


def verdict(folder, rows=KNOWN):
    """What the runs in `folder` differ in, said a line each; whether they hold."""
    held, new = known(differences(folder), rows)
    for row in rows:
        for run in row.runs:
            shown = [name for name in row.names if (row, run, name) in held]
            if shown:
                print("rehearsal: known: run `%s`, step %s: %s: %s" % (run, row.tag, ", ".join(shown), row.why))
            gone = [name for name in row.names if name not in shown]
            if gone and row.tag in notes(folder, run):
                print("rehearsal: note: run `%s`, step %s: %s differs no more: take it out of KNOWN" % (run, row.tag, ", ".join(gone)))
    for run, tag in dict.fromkeys((run, tag) for run, tag, _name in new):
        names = [name for r, t, name in new if (r, t) == (run, tag)]
        said = "moved pieces or wrote other files with nothing changed" if run == "again" else "does not give what a cold run of the edited map gives"
        print("rehearsal: FAILED: run `%s`, step %s %s (%d): %s" % (run, tag, said, len(names), ", ".join(names[:6])))
    return not new


def rehearse(folder, workers=1, beside=2, last=None):
    """Every run in `folder`, at most `beside` at once; stops at the first step that fails."""
    tags, waiting, running, failed = steps(), list(RUNS), {}, ""
    try:
        while (waiting or running) and not failed:
            for name in [name for name in waiting if RUNS[name].after not in {*waiting, *running}][:beside - len(running)]:
                waiting.remove(name)
                with open(os.path.join(folder, name + ".log"), "w", encoding="utf-8") as log:
                    running[name] = driver(folder, name, tags[0], last or tags[-1], workers, stdout=log)
            time.sleep(0.2)
            for name in [name for name, child in running.items() if child.poll() is not None]:
                failed = failed or (name if running.pop(name).returncode else "")
    finally:
        for child in running.values():
            child.terminate()
            child.wait()
    if failed:
        raise Failed(tail(os.path.join(folder, failed + ".log"), 40))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("what", nargs="?", default="run", choices=("run", "one", "verdict", "inside"))
    parser.add_argument("rest", nargs="*")
    parser.add_argument("--out")
    parser.add_argument("--workers", type=int, default=1)
    parser.add_argument("--beside", type=int, default=2)
    parser.add_argument("--keep", action="store_true")
    a = parser.parse_args(argv)
    try:
        if a.what == "inside":
            run_steps(*a.rest)
            return 0
        if a.what == "verdict":
            return 0 if verdict(os.path.abspath(a.rest[0])) else 1
        if not shutil.which("bwrap"):
            print("rehearsal: NOT RUN: bwrap is not on PATH, so nothing would hold the steps to the scratch folder")
            return 3
        if a.what == "one":
            folder, name, tag = os.path.abspath(a.rest[0]), a.rest[1], a.rest[2]
            child = driver(folder, name, tag, a.rest[-1], a.workers, stdout=subprocess.PIPE)
            print(child.communicate()[0], end="")
            return child.returncode
        return whole(a)
    except Failed as error:
        print("rehearsal: FAILED: %s" % error)
        return 1


def whole(a):
    from bake.shared import paths
    folder = os.path.abspath(a.out) if a.out else tempfile.mkdtemp(prefix="rehearsal-", dir=paths.scratch())
    began = time.time()
    os.makedirs(folder, exist_ok=True)
    try:
        rehearse(folder, a.workers, a.beside)
        rows = [row for name in RUNS for row in notes(folder, name).values()]
        holds = verdict(folder)
        print("rehearsal: %s: %d steps, %d runs, %.0f s (%.0f s of the processor), largest process %d MB" % (
            "passed" if holds else "FAILED", len(steps()) - 1, len(RUNS), time.time() - began, sum(row["cpu"] for row in rows), max(row["mb"] for row in rows)))
        return 0 if holds else 1
    finally:
        if not a.keep:
            from tools import rehearsal_world as world
            world.remove(folder)


if __name__ == "__main__":
    sys.exit(main())
