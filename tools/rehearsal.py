#!/usr/bin/env python3
"""The rehearsal bake (FEAT.708): the release's own steps, by its own runner (bake/step_folders.py), on the made-up map of tools/rehearsal_world.py.

    python3 tools/rehearsal.py [--out=DIR] [--workers=N] [--keep]    every run, then what differs; exit 0 passed, 1 a step failed or a result differs, 3 not run
    python3 tools/rehearsal.py one DIR RUN TAG [LAST] [--workers=N]  steps TAG to LAST of one run in the kept folder DIR (made when it is not there)
    python3 tools/rehearsal.py verdict DIR                           what differs in DIR

The runs, each every step of RELEASE_STEPS but the ones of LEFT_OUT, in the recipe's order:
  first    on an empty store
  again    on the store `first` left, every step told to run again: it moves no piece and writes the same bytes, and the runner finds nothing to do
  edited   the edited map (a room moved, an exit given a door, a room gone) as the next release after `first` and `again`
  cold     the edited map on a store of its own, in a checkout of its own, beside the others: the same files and pieces as `edited`

Everything lies in DIR: two made-up checkouts, two stores, the caches, the scratch. bwrap binds the rest of the machine read-only."""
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


class Run(NamedTuple):
    side: str
    edited: bool = False
    forced: bool = False


RUNS = {"first": Run("kept"), "again": Run("kept", forced=True), "edited": Run("kept", edited=True), "cold": Run("cold", edited=True)}
BESIDE = (("first", "again", "edited"), ("cold",))


class Known(NamedTuple):
    run: str
    tag: str
    name: str
    why: str


KNOWN = ()
OF_THE_RUN = (".code",)


class Failed(RuntimeError):
    pass


def steps():
    from bake import recipe
    return [tag for tag in recipe.RELEASE_STEPS if tag not in LEFT_OUT or tag == STAND_IN]


def environment(folder, side, workers):
    own = os.path.join(folder, side)
    held = {name: value for name, value in os.environ.items() if not name.startswith(("PF_", "MUME_", "INDEMMA_", "BAKE_", "GODOT_"))}
    held.update(MUME_STORAGE=os.path.join(own, "storage"), MUME_BAKE_STORE=os.path.join(own, "store", "pieces.sqlite"), MUME_BAKE_RUNS=os.path.join(own, "runs"),
                MUME_CACHE=os.path.join(own, "cache"), MUME_STORE_REPO=os.path.join(own, "arda"), MUME_MAP=os.path.join(own, "checkout", "data", "map"),
                MUME_MACHINE_CONF=os.path.join(own, "machine.conf"), BAKE_LOCK=os.path.join(own, "bake.lock"), BAKE_LOCK_HELD="1",
                BAKE_POOL_PEAKS=os.path.join(own, "peaks.json"), BAKE_WORKERS=str(workers), BAKE_JOBS=str(workers), BAKE_PIECE_WORKERS=str(workers),
                SCRATCH=os.path.join(own, "scratch"), TMPDIR=os.path.join(own, "scratch"), GIT_CEILING_DIRECTORIES=folder, PYTHONHASHSEED="0")
    return held


def make(folder):
    """The two made-up checkouts of a rehearsal in `folder`, with their folders."""
    from tools import rehearsal_world as world
    for side in sorted({run.side for run in RUNS.values()}):
        own = os.path.join(folder, side)
        for name in ("storage", "store", "runs", "cache", "scratch"):
            os.makedirs(os.path.join(own, name))
        world.make(os.path.join(own, "checkout"), os.path.join(own, "arda"))
        world.lay_map(os.path.join(own, "checkout"), world.World() if side == "kept" else world.World().edited())


def inside(folder, side, command, workers=1, **popen):
    """`command` in the checkout of `side`, where only `folder` can be written."""
    shut = ["bwrap", "--die-with-parent", "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc", "--bind", folder, folder,
            "--chdir", os.path.join(folder, side, "checkout"), "--"]
    return subprocess.Popen([*shut, *command], env=environment(folder, side, workers), text=True, **popen)


def driver(folder, name, first, last, workers):
    command = [sys.executable, "tools/rehearsal.py", "inside", folder, name, first, last]
    return inside(folder, RUNS[name].side, command, workers, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)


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
    run, work = RUNS[name], os.path.join(folder, RUNS[name].side, "work-" + name)
    fresh = not os.path.isdir(work)
    if fresh and run.edited and run.side == "kept":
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
    """The steps `first` to `last` of run `name`, in this side's checkout; a row for each into <folder>/<name>.jsonl."""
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
            seq, began = step_folders._store_seq(), time.time()
            if tag == STAND_IN:
                stand_in(paths.map_path())
                code = 0
            else:
                code = step_folders.run(tag, work, commands[tag])
            seconds, kinds = time.time() - began, step_folders.kind_writes(tag)
            row = {"tag": tag, "code": code, "seconds": round(seconds, 1), "mb": resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss >> 10,
                   "moved": moved(seq, kinds), "files": files(os.path.join(work, tag, "out")), "pieces": {} if code else pieces(kinds)}
            note(folder, name, row)
            print("%s: step %s: exit %d, %.1f s" % (name, tag, code, seconds), flush=True)
            if code:
                raise Failed("run `%s`, step %s stopped (exit %d):\n%s" % (name, tag, code, tail(os.path.join(work, tag, step_folders.LOG))))
    if last == tags[-1] and RUNS[name].side == "kept":
        finish(folder, name, work)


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


def known(found, rows=None):
    """({known row: the differences it holds}, [the differences no row holds])."""
    held, new = {}, []
    for run, tag, name in found:
        row = next((row for row in (KNOWN if rows is None else rows) if (row.run, row.tag) == (run, tag) and (name == row.name or name.startswith(row.name + " "))), None)
        if row:
            held.setdefault(row, []).append(name)
        else:
            new.append((run, tag, name))
    return held, new


def verdict(folder):
    """What the runs in `folder` differ in, said a line each; whether they hold."""
    held, new = known(differences(folder))
    for row, names in held.items():
        print("rehearsal: known: run `%s`, step %s: %s (%d): %s" % (row.run, row.tag, row.name, len(names), row.why))
    for row in KNOWN:
        if row not in held and all(tag in notes(folder, name) for name, tag in ((row.run, row.tag), ("first" if row.run == "again" else "cold", row.tag))):
            print("rehearsal: note: run `%s`, step %s: %s differs no more: take its row out of KNOWN" % (row.run, row.tag, row.name))
    for run, tag in dict.fromkeys((run, tag) for run, tag, _name in new):
        names = [name for r, t, name in new if (r, t) == (run, tag)]
        said = "moved pieces or wrote other files with nothing changed" if run == "again" else "does not give what a cold run of the edited map gives"
        print("rehearsal: FAILED: run `%s`, step %s %s (%d): %s" % (run, tag, said, len(names), ", ".join(names[:6])))
    return not new


def rehearse(folder, workers=1, last=None):
    """Every run in `folder`, the cold one beside the others; stops at the first step that fails."""
    tags = steps()
    waiting = [list(names) for names in BESIDE]
    running, failed = {}, []
    while running or any(waiting):
        for names in waiting:
            if names and RUNS[names[0]].side not in running and not failed:
                name = names.pop(0)
                log = open(os.path.join(folder, name + ".log"), "w", encoding="utf-8")
                command = [sys.executable, "tools/rehearsal.py", "inside", folder, name, tags[0], last or tags[-1]]
                running[RUNS[name].side] = (name, inside(folder, RUNS[name].side, command, workers, stdout=log, stderr=subprocess.STDOUT), log)
        if failed and not running:
            break
        time.sleep(0.2)
        for side, (name, child, log) in list(running.items()):
            if child.poll() is None:
                continue
            log.close()
            del running[side]
            if child.returncode:
                failed.append(name)
                for _name, other, _log in running.values():
                    other.terminate()
    if failed:
        raise Failed(tail(os.path.join(folder, failed[0] + ".log"), 40))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("what", nargs="?", default="run", choices=("run", "one", "verdict", "inside"))
    parser.add_argument("rest", nargs="*")
    parser.add_argument("--out")
    parser.add_argument("--workers", type=int, default=1)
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
            if not os.path.isdir(folder):
                make(folder)
            child = driver(folder, name, tag, a.rest[-1], a.workers)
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
    try:
        make(folder)
        rehearse(folder, a.workers)
        rows = [row for name in RUNS for row in notes(folder, name).values()]
        holds = verdict(folder)
        print("rehearsal: %s: %d steps, %d runs, %.0f s, largest process %d MB" % ("passed" if holds else "FAILED", len(steps()) - 1, len(RUNS), time.time() - began,
                                                                                  max(row["mb"] for row in rows)))
        return 0 if holds else 1
    finally:
        if not a.keep:
            from tools import rehearsal_world as world
            world.remove(folder)


if __name__ == "__main__":
    sys.exit(main())
