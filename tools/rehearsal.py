#!/usr/bin/env python3
"""The rehearsal bake (FEAT.708): the release's own steps, by its own runner (bake/step_folders.py), on the made-up map of tools/rehearsal_world.py.

    python3 tools/rehearsal.py [--out=DIR] [--beside=N] [--keep] [--fresh]    every run, then what differs
    python3 tools/rehearsal.py one KEPT RUN TAG [LAST]    steps TAG to LAST of one run in a kept folder, with the code that folder holds
    python3 tools/rehearsal.py verdict KEPT               what differs in a kept folder

Exit 0 passed (or passed before: --fresh runs it all the same), 1 a step failed, 3 not run, 4 every step ran and a result differs or a step made nothing.

The runs, each every step of RELEASE_STEPS but the ones of LEFT_OUT, in the recipe's order:
  first    on an empty store
  again    on a copy of what `first` left, every step told to run again: it moves no piece and writes the same bytes, and the runner finds nothing to do
  edited   on a copy of what `first` left, the edited map (a room moved, an exit given a door, a room gone) as its next release
  cold     the edited map on an empty store, with two workers where the others have one: the same files and pieces as `edited`

Every rehearsal makes a new folder in DIR (default <storage>/rehearsal) and writes and removes only that one. It holds a side for each run: a made-up checkout,
a store, the caches, the scratch. bwrap binds the rest of the machine read-only and mounts each side at the same path. The folder of a rehearsal that did not
pass is kept, the newest one only. A pass is remembered by the sums of all the rehearsal copies or runs (<git common dir>/rehearsal-passes)."""
from __future__ import annotations

import argparse
import contextlib
import hashlib
import importlib
import importlib.metadata
import json
import os
import resource
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import traceback
from typing import NamedTuple

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, PROJECT)

GODOT = "it runs Godot"
WHOLE = "it reads the files of 8f, which runs Godot"
LEFT_OUT = {
    "8g": GODOT,
    "8f": GODOT,
    "8t": GODOT + "; its pieces are made up from the map's rooms (stand_in()), for 8tp, 8te and 8u",
    "8n": WHOLE,
    "9": WHOLE + ", and the record of every step",
    "10": WHOLE + ", and step 9's manifest",
    "11": "it writes data/world",
    "12": "it pushes to the store",
}
MAKES_NOTHING = {"7v": "no gem with a palisade ring stands on the made-up map, so no way of it has a ring gate"}
STAND_IN = "8t"
HERE, NEW = "here", "new"
PREFIX = "rehearsal-"
STEP_LIMIT = 900
HUNG = 124
PASSED, FAILED, NOT_RUN, DIFFERS = 0, 1, 3, 4
PASSES_KEPT = 40
ENDED_AFTER = 2 * 24 * 3600
SHUT = ("bwrap", "--die-with-parent", "--unshare-pid", "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc")


class Run(NamedTuple):
    after: str = ""
    edited: bool = False
    forced: bool = False
    workers: int = 1


RUNS = {"first": Run(), "again": Run(after="first", forced=True), "edited": Run(after="first", edited=True), "cold": Run(edited=True, workers=2)}


class Known(NamedTuple):
    runs: tuple
    tag: str
    names: tuple
    ticket: str
    why: str


POSITION = "the piece holds positions in the store's journal, which another run on the store moves"
KNOWN = (
    Known(("edited",), "5", ("mountain_block",), "FEAT.586", "the piece holds two clock readings (clearance_seconds, unpit_seconds)"),
    Known(("edited",), "6e", ("edge_land.inputs",), "FEAT.586", POSITION),
    Known(("edited",), "8x", ("baked_export",), "FEAT.586", POSITION),
    Known(("edited",), "8y", ("verify_pieces_verdict layout_pieces",), "FEAT.586", "the verdict holds the sum of step 8x's baked_export, which holds positions"),
    Known(("again", "edited"), "8te", ("room_tiles.export",), "FEAT.586", POSITION),
    Known(("again", "edited"), "8ce", ("side_chunk.export",), "FEAT.586", POSITION),
)
OF_THE_RUN = (".code",)
REMEMBERED = ("side_models:size ",)


class Failed(RuntimeError):
    pass


class Hung(RuntimeError):
    pass


def steps():
    from bake import recipe
    return [tag for tag in recipe.RELEASE_STEPS if tag not in LEFT_OUT or tag == STAND_IN]


def environment(folder, workers):
    """What the steps see: the words of the machine alone (rehearsal_world.clean()), so no switch of the caller's shell, and every path in the side."""
    from tools import rehearsal_world as world
    own = os.path.join(folder, HERE)
    held = world.clean()
    held.update(MUME_STORAGE=os.path.join(own, "storage"), MUME_BAKE_STORE=os.path.join(own, "store", "pieces.sqlite"), MUME_BAKE_RUNS=os.path.join(own, "runs"),
                MUME_CACHE=os.path.join(own, "cache"), MUME_STORE_REPO=os.path.join(own, "arda"), MUME_MAP=os.path.join(own, "checkout", "data", "map"),
                MUME_MACHINE_CONF=os.path.join(own, "machine.conf"), BAKE_LOCK=os.path.join(own, "bake.lock"), BAKE_LOCK_HELD="1",
                BAKE_POOL_PEAKS=os.path.join(own, "peaks.json"), BAKE_WORKERS=str(workers), BAKE_JOBS=str(workers), BAKE_PIECE_WORKERS=str(workers),
                SCRATCH=os.path.join(own, "scratch"), TMPDIR=os.path.join(own, "scratch"), GIT_CEILING_DIRECTORIES=folder, PYTHONHASHSEED="0")
    return held


def owner(folder):
    """What the rehearsal that made `folder` wrote of itself: {pid, start, maker}, {kept} once it is kept; {} for a folder no rehearsal made."""
    from bake.shared import paths
    try:
        with open(os.path.join(folder, paths.OWNER_FILE), encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return {}


def status_tool(name):
    if os.path.join(PROJECT, "tools") not in sys.path:
        sys.path.append(os.path.join(PROJECT, "tools"))
    return importlib.import_module(name)


def maker():
    return status_tool("status_store").session().get("session", "")


def board():
    """What the board says of the sessions of this machine (tools/status.py sessions_here()): the ids it calls closed and the ids that have a live
    process; None when it cannot be read."""
    try:
        rows = status_tool("status").sessions_here()
    except Exception:
        return None
    return {"closed": {row["id"] for row in rows if row["status"] == "closed"}, "process": {row["id"] for row in rows if row.get("folder")}}


def own(folder, **said):
    from bake.shared import paths
    with open(os.path.join(folder, paths.OWNER_FILE), "w", encoding="utf-8") as handle:
        json.dump(said, handle)


def rehearsals(root):
    """[(folder, its owner())] of every rehearsal's folder in `root`."""
    found = [os.path.join(root, name) for name in sorted(os.listdir(root)) if name.startswith(PREFIX)]
    return [(folder, said) for folder in found if not os.path.islink(folder) for said in (owner(folder),) if said]


def new_folder(root):
    """A new folder in `root` for one rehearsal, once the folders of killed ones are swept."""
    from bake.shared import paths
    from tools import rehearsal_world as world
    os.makedirs(root, exist_ok=True)
    for folder, said in rehearsals(root):
        if not said.get("kept") and paths._start_time(said["pid"]) != said["start"]:
            world.remove(folder)
    folder = tempfile.mkdtemp(prefix=PREFIX, dir=root)
    own(folder, pid=os.getpid(), start=paths._start_time(os.getpid()), maker=maker(), machine=status_tool("status_store").machine())
    return folder


def kept_limit():
    from bake.shared import paths
    return int(paths.machine("REHEARSAL_KEEPS"))


def kept_folders(root, besides=None):
    return [(older, said) for older, said in rehearsals(root) if said.get("kept") and older != besides]


def ended(folder, said, seen):
    """Whether the session that made `folder` is over: the board says closed, or it has no live process and the folder is older than ENDED_AFTER.
    What is unclear, and a folder of another machine, counts as living."""
    if said.get("machine", status_tool("status_store").machine()) != status_tool("status_store").machine():
        return False
    if seen is not None and said["maker"] in seen["closed"]:
        return True
    if seen is not None and said["maker"] in seen["process"]:
        return False
    try:
        return time.time() - os.path.getmtime(folder) > ENDED_AFTER
    except OSError:
        return False


def room_for_one_more(root, mine, besides=None):
    """What gives way for one more kept folder in `root`: (the maker's own older green folders, the folders without a maker or of ended sessions to clear,
    the folders that stay and block when those do not make room)."""
    others = kept_folders(root, besides)
    own_green = [older for older, said in others if mine and said.get("maker") == mine and said.get("green")]
    staying = [(older, said) for older, said in others if older not in own_green]
    over = len(staying) + 1 - kept_limit()
    if over <= 0:
        return own_green, [], []
    clearing = [older for older, said in staying if not said.get("maker")]
    if len(clearing) < over:
        seen = board()
        clearing += [older for older, said in staying if said.get("maker") and said["maker"] != mine and ended(older, said, seen)]
    clearing = clearing[:over]
    blocked = [(older, said) for older, said in staying if older not in clearing]
    return own_green, clearing, blocked if len(clearing) < over else []


def clearing_words(blocked):
    lines = ["rehearsal:   %s (maker %s)" % (older, said.get("maker") or "none") for older, said in blocked]
    return lines + ["rehearsal: clear a folder you have looked at with `chmod -R u+w FOLDER && rm -r FOLDER`, or raise REHEARSAL_KEEPS in machine.conf"]


def keep(folder):
    """`folder` kept for a look: the maker's older green kept folders and, over the limit, what has no maker or an ended session removed; the folder just
    made stays whatever happens."""
    from tools import rehearsal_world as world
    mine = owner(folder).get("maker") or maker()
    own_green, clearing, blocked = room_for_one_more(os.path.dirname(folder), mine, folder)
    gone = own_green + clearing
    for older in gone:
        world.remove(older)
    own(folder, **{**owner(folder), "kept": True, "maker": mine})
    print("rehearsal: kept: %s (python3 tools/rehearsal.py verdict KEPT says what differs)" % folder)
    print("rehearsal: removed: %s" % (", ".join(gone) if gone else "no folder"))
    if blocked:
        print("rehearsal: %d kept folders pass REHEARSAL_KEEPS=%d and none of them may give way:" % (len(blocked) + 1, kept_limit()))
        print("\n".join(clearing_words(blocked)))


def lay(folder):
    """The side every run of `folder` starts from: a made-up checkout of the tree as it stands, with its empty folders."""
    from tools import rehearsal_world as world
    side = os.path.join(folder, NEW)
    for part in ("storage", "store", "runs", "cache", "scratch"):
        os.makedirs(os.path.join(side, part))
    world.make(os.path.join(side, "checkout"), os.path.join(side, "arda"))
    world.lay_map(os.path.join(side, "checkout"), world.World(), world.clean())


def make(folder, name):
    """The side of run `name` in `folder`: a copy of the run it comes after, else of the new side."""
    from tools import rehearsal_world as world
    run, side = RUNS[name], os.path.join(folder, name)
    os.makedirs(os.path.join(folder, HERE), exist_ok=True)
    shutil.copytree(os.path.join(folder, run.after or NEW), side, symlinks=True)
    if run.edited and not run.after:
        world.lay_map(os.path.join(side, "checkout"), world.World().edited(), world.clean())


def bwrap_reason():
    """Why bwrap cannot hold the steps here, "" when it can."""
    from bake import step_folders
    return step_folders.sandbox_reason(("--unshare-pid",))


def recorded_models(root=None):
    root = root or PROJECT
    path = os.path.join(root, "data", "world", "manifest.json")
    try:
        with open(path, encoding="utf-8") as handle:
            record = json.load(handle)
    except (OSError, ValueError):
        return None
    code = record.get("code")
    if not isinstance(code, dict):
        return None
    found = set()
    for step in code.values():
        for row in (step or {}).get("reads", ()):
            if len(row) >= 2 and isinstance(row[1], str) and row[1].startswith("assets/") and row[1].endswith((".glb", ".gltf")) and row[2:3] != ["none"]:
                found.add(row[1])
    return sorted(found) if found else None


def missing_models(root=None):
    models = recorded_models(root)
    if models is None:
        return None
    root = root or PROJECT
    return [name for name in models if not os.path.isfile(os.path.join(root, name))]


def refused():
    """Why the rehearsal cannot run here, "" when it can."""
    why = bwrap_reason()
    if why:
        return why
    missing = missing_models()
    if missing is None:
        print("rehearsal: note: no record of the steps' reads at data/world/manifest.json, so the models a step opens are not checked", file=sys.stderr)
        return ""
    if missing:
        return "%d models a step opens are missing from this checkout: %s" % (len(missing), ", ".join(missing))
    return ""


def driver(folder, name, first, last, **popen):
    """The steps `first` to `last` of run `name` in its side's checkout, in a process of its own that can write only `folder`. Each side is mounted at the same
    path, so that no path tells them apart; no process of a step outlives it."""
    command = [*SHUT, "--bind", folder, folder, "--bind", os.path.join(folder, name), os.path.join(folder, HERE), "--chdir", os.path.join(folder, HERE, "checkout"),
               "--", sys.executable, "tools/rehearsal.py", "inside", folder, name, first, last]
    return subprocess.Popen(command, env=environment(folder, RUNS[name].workers), text=True, stderr=subprocess.STDOUT, **popen)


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
        held = {"key": str(room.id), "hidden": False, "lift": 0.0, "terrain_type": 0, "ground_color": [0.4, 0.41, 0.35, 1.0],
                "map_origin": [16.0 * x, 16.0 * y], "room_scale": [1.0, 1.0]}
        if corners[0, 0] < 0.5:
            held.update(road_widths=[3.6, 0.0, 3.6, 0.0], edge_widths=[3.6, 0.0, 3.6, 0.0], road_styles=[1.0] * 4, road_offsets=[float(corners[1, 1])] * 4)
        raw = game_file.encode(held, native=True)
        made.append({"id": str(room.id), "frame": "world", "storey": z, "cell": [x, y], "asks": [], "overlay": b"\1" * 8,
                     "numbers": {"digest": hashlib.sha256(raw).hexdigest(), "raw": raw, "asks": [], "others": []},
                     "families": {"ground": {"stamp": hashlib.sha256(said).hexdigest(), "emit": emit}}})
    store = Store(paths.bake_store())
    try:
        seen, numbers_seen = set(), set()
        produce.put_chunk(store, made, "made up", seen, "made up", numbers_seen=numbers_seen)
        produce.sweep(store, seen, numbers_seen=numbers_seen)
        with store.tx() as tx:
            for name in ("code", "dial"):
                tx.put(kinds.FILE, name, {"made up": "0" * 64} if name == "code" else "0" * 64, produce.STEP)
    finally:
        store.close()
    return 0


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


@contextlib.contextmanager
def limited():
    """Hung raised in what runs longer than STEP_LIMIT seconds."""
    def stop(_signum, _frame):
        raise Hung
    before = signal.signal(signal.SIGALRM, stop)
    signal.alarm(STEP_LIMIT)
    try:
        yield
    finally:
        signal.alarm(0)
        signal.signal(signal.SIGALRM, before)


def run_steps(folder, name, first, last):
    """The steps `first` to `last` of run `name`, in its side's checkout; a row for each into <folder>/<name>.jsonl."""
    from bake import step_folders
    from bake.shared import code_ran, paths
    for where in (PROJECT, paths.bake_store(), paths.storage(), paths.cache(create=False), paths.bake_runs(), paths.scratch(), paths.map_path(), paths.arda(), step_folders.WORLD,
                  step_folders.lock_path(), paths.store_repo()):
        if not os.path.realpath(where).startswith(os.path.realpath(folder) + os.sep):
            raise Failed("%s lies outside %s" % (where, folder))
    with limited():
        work = begin(folder, name)
    commands = step_folders.release_commands(work, paths.map_path())
    tags = steps()
    with code_ran.source_cache(work):
        for tag in tags[tags.index(first):tags.index(last) + 1]:
            seq, began, used = step_folders._store_seq(), time.time(), cpu()
            try:
                with limited():
                    code = stand_in(paths.map_path()) if tag == STAND_IN else step_folders.run(tag, work, commands[tag])
            except Hung:
                code = HUNG
            seconds, kinds = time.time() - began, step_folders.kind_writes(tag)
            row = {"tag": tag, "code": code, "seconds": round(seconds, 1), "cpu": round(cpu() - used, 1), "mb": resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss >> 10,
                   "moved": [] if code else moved(seq, kinds), "files": {} if code else files(os.path.join(work, tag, "out")), "pieces": {} if code else pieces(kinds)}
            note(folder, name, row)
            print("%s: step %s: exit %d, %.1f s" % (name, tag, code, seconds), flush=True)
            if code:
                raise Failed("%s:\n%s" % (stopped(name, tag, code), tail(os.path.join(work, tag, step_folders.LOG))))
    if last == tags[-1] and name in {run.after for run in RUNS.values()}:
        finish(folder, name, work)


def stopped(name, tag, code):
    return "run `%s`, step %s stopped (%s)" % (name, tag, "it ran over %d s" % STEP_LIMIT if code == HUNG else "exit %d" % code)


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
    """[(run, tag, name)] where a rerun moved a piece or wrote another file, and where the edited run is not the cold one. A piece of
    REMEMBERED that only the edited run has is none: side_keys.finish() keeps the size of every model file an earlier run read, also of one
    no room reads any more, so its change recomputes at most too much. One the edited run lacks, or has otherwise, is."""
    first, again, edited, cold = (notes(folder, name) for name in RUNS)
    found = []
    for tag in steps():
        if tag in first and tag in again:
            found += [("again", tag, name) for name in sorted(set(again[tag]["moved"]) | set(unlike(first[tag]["files"], again[tag]["files"])))]
        if tag in edited and tag in cold:
            found += [("edited", tag, name) for part in ("files", "pieces") for name in unlike(edited[tag][part], cold[tag][part])
                      if name in cold[tag][part] or not name.startswith(REMEMBERED)]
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


def faults(folder):
    """What keeps the runs in `folder` from proving anything: a step a run has no row of, one that stopped."""
    found = []
    for name in RUNS:
        rows = notes(folder, name)
        missing = [tag for tag in steps() if tag not in rows]
        found += ["run `%s` did not get to: %s" % (name, ", ".join(missing))] if missing else []
        found += [stopped(name, tag, row["code"]) for tag, row in rows.items() if row["code"]]
    return found


def idle(folder):
    """The steps the made-up map gives nothing to make, though MAKES_NOTHING does not name them: nothing of them is compared."""
    return [tag for tag, row in notes(folder, "first").items() if tag not in MAKES_NOTHING and not (row["code"] or row["files"] or row["moved"])]


def unreached(folder):
    """The steps whose `edited` run left everything as `first` had it: the edit does not try them."""
    first, edited = notes(folder, "first"), notes(folder, "edited")
    return [tag for tag in steps() if tag in first and tag in edited and not edited[tag]["moved"] and edited[tag]["files"] == first[tag]["files"]]


def verdict(folder, rows=KNOWN):
    """What the runs in `folder` differ in, said a line each; PASSED, FAILED or DIFFERS."""
    broken, (held, new) = faults(folder), known(differences(folder), rows)
    for row in rows:
        for run in row.runs:
            shown = [name for name in row.names if (row, run, name) in held]
            if shown:
                print("rehearsal: known: run `%s`, step %s: %s: %s (%s)" % (run, row.tag, ", ".join(shown), row.why, row.ticket))
            gone = [name for name in row.names if name not in shown]
            if gone and row.tag in notes(folder, run):
                print("rehearsal: note: run `%s`, step %s: %s differs no more: take it out of KNOWN (%s)" % (run, row.tag, ", ".join(gone), row.ticket))
    for tag, why in MAKES_NOTHING.items():
        row = notes(folder, "first").get(tag)
        if row and (row["files"] or row["moved"]):
            print("rehearsal: note: step %s makes something now: take it out of MAKES_NOTHING" % tag)
        elif row:
            print("rehearsal: known: step %s made nothing: %s" % (tag, why))
    if unreached(folder):
        print("rehearsal: not reached by the edit, so not tried by it: %s" % ", ".join(unreached(folder)))
    for run, tag in dict.fromkeys((run, tag) for run, tag, _name in new):
        names = [name for r, t, name in new if (r, t) == (run, tag)]
        said = "moved pieces or wrote other files with nothing changed" if run == "again" else "does not give what a cold run of the edited map gives"
        print("rehearsal: DIFFERS: run `%s`, step %s %s (%d): %s" % (run, tag, said, len(names), ", ".join(names[:6])))
    for tag in idle(folder):
        print("rehearsal: DIFFERS: run `first`, step %s made no file and no piece, so nothing of it is compared: the made-up map lacks what it works on" % tag)
    for said in broken:
        print("rehearsal: FAILED: %s" % said)
    return FAILED if broken else DIFFERS if new or idle(folder) else PASSED


def rehearse(folder, beside):
    """Every run in `folder`, at most `beside` at once; stops at the first step that fails."""
    tags, waiting, running, failed = steps(), list(RUNS), {}, ""
    try:
        while (waiting or running) and not failed:
            for name in [name for name in waiting if RUNS[name].after not in {*waiting, *running}][:beside - len(running)]:
                waiting.remove(name)
                make(folder, name)
                with open(os.path.join(folder, name + ".log"), "w", encoding="utf-8") as log:
                    running[name] = driver(folder, name, tags[0], tags[-1], stdout=log)
            time.sleep(0.2)
            for name in [name for name, child in running.items() if child.poll() is not None]:
                failed = failed or (name if running.pop(name).returncode else "")
    finally:
        for child in running.values():
            child.terminate()
            child.wait()
    if failed:
        print(tail(os.path.join(folder, failed + ".log"), 40), end="")
        raise Failed(next((stopped(failed, tag, row["code"]) for tag, row in notes(folder, failed).items() if row["code"]), "run `%s` stopped outside its steps" % failed))


def sums(folder):
    """One sum of all a rehearsal in `folder` copies or runs: its new side, what that side links to, this Python and its packages."""
    from tools import rehearsal_world as world
    packages = sorted((said.metadata["Name"] or "", said.version) for said in importlib.metadata.distributions())
    return hashlib.sha256(repr((sys.version, packages, world.summed(os.path.join(folder, NEW)))).encode()).hexdigest()


def passes():
    from bake.shared import paths
    common = paths.common_dir()
    return os.path.join(common, "rehearsal-passes") if common else ""


def passed_before(summed):
    path = os.path.join(passes(), summed)
    if not passes() or not os.path.isfile(path):
        return ""
    with open(path, encoding="utf-8") as handle:
        return handle.read().strip()


def remember(summed, said):
    if not passes():
        return
    os.makedirs(passes(), exist_ok=True)
    with open(os.path.join(passes(), summed), "w", encoding="utf-8") as handle:
        handle.write(said + "\n")
    for older in sorted((entry.path for entry in os.scandir(passes())), key=os.path.getmtime)[:-PASSES_KEPT]:
        os.remove(older)


def refusal(blocked):
    print("rehearsal: NOT RUN: %d kept folders would pass REHEARSAL_KEEPS=%d and none of them may give way:" % (len(blocked) + 1, kept_limit()))
    print("\n".join(clearing_words(blocked)))
    return NOT_RUN


def outcome_of(folder, beside, fresh, blocked=(), keeping=False):
    """The rehearsal in the new folder `folder`, its last line said; PASSED, FAILED, DIFFERS or, when a folder to keep has no room, NOT_RUN."""
    began = time.time()
    lay(folder)
    summed = sums(folder)
    before = "" if fresh else passed_before(summed)
    if blocked and (keeping or not before):
        return refusal(blocked)
    if before:
        since = time.strftime("%H:%M", time.localtime(os.path.getmtime(os.path.join(passes(), summed))))
        print("rehearsal: passed before, held from %s, nothing it copies or runs has changed since: %s" % (since, before))
        return PASSED
    rehearse(folder, beside)
    outcome = verdict(folder)
    rows = [row for name in RUNS for row in notes(folder, name).values()]
    said = "%d steps, %d runs, %.0f s (%.0f s of the processor), largest process %d MB" % (
        len(steps()) - 1, len(RUNS), time.time() - began, sum(row["cpu"] for row in rows), max(row["mb"] for row in rows))
    print("rehearsal: %s: %s" % ({PASSED: "passed", FAILED: "FAILED", DIFFERS: "DIFFERS"}[outcome], said))
    if outcome == PASSED:
        remember(summed, said)
    return outcome


def whole(a):
    from bake.shared import paths
    from tools import rehearsal_world as world
    root = os.path.abspath(a.out or os.path.join(paths.storage(), "rehearsal"))
    blocked = room_for_one_more(root, maker())[2] if os.path.isdir(root) else []
    folder, outcome = new_folder(root), None
    try:
        outcome = outcome_of(folder, a.beside, a.fresh, blocked, a.keep)
    except Exception as error:
        outcome = FAILED
        if not isinstance(error, Failed):
            traceback.print_exc(file=sys.stdout)
        print("rehearsal: FAILED: %s" % (error or type(error).__name__))
    finally:
        if outcome in (FAILED, DIFFERS) or (a.keep and outcome not in (None, NOT_RUN)):
            own(folder, **{**owner(folder), "green": outcome == PASSED})
            keep(folder)
        else:
            world.remove(folder)
    return outcome


def kept(path):
    folder = os.path.abspath(path)
    if not owner(folder).get("kept"):
        raise Failed("%s is no folder a rehearsal kept" % folder)
    return folder


def one(path, name, first, last=None):
    folder = kept(path)
    if not os.path.isdir(os.path.join(folder, name)):
        make(folder, name)
    child = driver(folder, name, first, last or first, stdout=subprocess.PIPE)
    print(child.communicate()[0], end="")
    return child.returncode


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("what", nargs="?", default="run", choices=("run", "one", "verdict", "inside"))
    parser.add_argument("rest", nargs="*")
    parser.add_argument("--out")
    parser.add_argument("--beside", type=int, default=2)
    parser.add_argument("--keep", action="store_true")
    parser.add_argument("--fresh", action="store_true")
    a = parser.parse_args(argv)
    try:
        if a.what == "inside":
            run_steps(*a.rest)
            return PASSED
        if a.what == "verdict":
            return verdict(kept(*a.rest))
        for signum in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
            signal.signal(signum, lambda signum, _frame: sys.exit(128 + signum))
        why = refused()
        if why:
            print("rehearsal: NOT RUN: %s" % why)
            return NOT_RUN
        return one(*a.rest) if a.what == "one" else whole(a)
    except Failed as error:
        print("rehearsal: FAILED: %s" % error)
        return FAILED


if __name__ == "__main__":
    sys.exit(main())
