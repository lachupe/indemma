#!/usr/bin/env python3
"""The look-ahead after a red bake (BAKE.173). A release bake stops at its first red step and is resumed there, always. The look-ahead finds
the faults that wait behind it meanwhile: it runs the steps from the red one on in a throwaway copy of the piece store and of the kept run
folder, and brings back nothing but a list of what it saw.

    python3 -m bake.look_ahead start --kept=DIR --tag=TAG --map=MAP [--stopped]    bake/release.sh, once the failed run is kept
    python3 -m bake.look_ahead stop                                               bake/release.sh --run and the landing scripts, once their turn has come
    python3 -m bake.look_ahead trial [--store=FILE] [--map=MAP] [--go-on]         the steps a merge wakes, before its bake (BAKE.191); waits, prints the
                                                                                  list, exit 1 when a step is red
    python3 -m bake.look_ahead look RUN                                           the detached process start and trial make
    python3 -m bake.look_ahead inside RUN                                         what it runs in the sandbox

    <storage>/look-ahead/lock          held by the look-ahead that runs, its pid inside
    <storage>/look-ahead/<run>/faults.txt   the list, written anew after every step; logs/ the steps' logs, own.log its own words
    <storage>/look-ahead/<run>/copy/   the store, the run folder and what the steps write over the caches; removed at the end, however it ends

The copy is made under the bake lock (inherited from release.sh), which is let go at once after it. Everything later runs in one bwrap: the
whole disk read-only, only <run>/ and the Godot slot folder writable, the checkout's .godot and the shared caches under an overlay whose
changes lie in copy/. Steps 11 and 12 are never part of it.

A trial has no failed run: it copies the store alone (--store: the landing's), begins there as a release does, which takes over the finished steps
of the store's last good run (its map's path may differ, what the map holds is compared), and looks at every step. Before them come the checks
release.sh makes before step 1 that the merge decides (checks()); those of the machine and the worktree it leaves out. Its copy stays when a step is red: --go-on begins in it again after a mend, and the
steps that still hold are not run again. A landing or a bake stops it and removes the copy, as it does the look-ahead's.

A step that judges its own whole result tells the broken rule and goes on (bake/shared/fault.py). A step that fails in any other way makes
nothing; every step that reads files or piece kinds of it, directly or not, is left out and named, and each verify judges what is there."""
from __future__ import annotations

import argparse
import contextlib
import fcntl
import os
import shutil
import signal
import subprocess
import sys
import time

from bake import recipe, step_folders
from bake.shared import fault, manifest, paths, pool_size, step_record
from bake.shared import store as piece_store

TOLD = ("3y", "6w", "7y", "7s", "7sy", "7k", "7ky", "8o", "8y")
FREE_GB = 20
MEMORY_MB = 8000
STOP_S = 10
KEEP_LISTS = 5
TAIL = 15
REFUSED = 75
COPY, LIST, LOGS, PLAN, OWN = "copy", "faults.txt", "logs", "plan.json", "own.log"
OF_THE_LANDING = ("GODOT_SLOT_PACKAGE", "BAKE_LOCK_HELD", "LANDING_QUEUE_HELD", "LAND_QUEUE_HELD", "LAND_TURN_TICKET")
SANDBOX = ("bwrap", "--die-with-parent", "--ro-bind", "/", "/")


class Stopped(BaseException):
    pass


def say(text):
    print("look-ahead: " + text, flush=True)


def home():
    return os.path.join(paths.storage(), "look-ahead")


def lock_file():
    return os.path.join(home(), "lock")


def copy_of(run, *names):
    return os.path.join(run, COPY, *names)


def work_of(run):
    return copy_of(run, "work")


def notes_of(run):
    return copy_of(run, "told")


def runs():
    """The look-aheads' folders, the newest first."""
    found = [entry.path for entry in os.scandir(home()) if entry.is_dir(follow_symlinks=False)]
    return sorted(found, key=os.path.getmtime, reverse=True)


def steps():
    return [tag for tag in step_folders.order() if tag not in step_folders.OUTSIDE]


def sources(tag):
    """The steps before `tag` whose files, done.json or piece kinds it reads."""
    order = step_folders.order()
    kinds = set(step_folders.kind_reads(tag))
    found = {producer for producer in step_folders.links(tag).values() if producer != step_folders.DATA}
    return found | {before for before in order[:order.index(tag)] if kinds & set(step_folders.kind_writes(before))}


def pointless(tag, stopped=False):
    """Why a bake that ended at step `tag` has nothing to look ahead at, "" when it has."""
    known = steps()
    if stopped:
        return "the bake was stopped from outside, no step failed"
    if not tag:
        return "the bake ended before its first step"
    if tag not in known or tag == known[-1]:
        return "no judged step comes after step %s" % tag
    if known.index(tag) <= known.index(recipe.LAND_STEP):
        return "every later step reads what step %s makes" % tag
    return ""


def _store_files():
    store = paths.bake_store()
    return [path for path in (store, store + "-wal") if os.path.isfile(path)]


def _size(folder):
    return sum(os.lstat(os.path.join(base, name)).st_size for base, _dirs, files in os.walk(folder) for name in files)


def no_room(kept=None, copied=False):
    """Why the machine cannot hold a look-ahead of the run `kept` now, "" when it can. `copied`: its copy is there already."""
    need = 0 if copied else sum(os.path.getsize(path) for path in _store_files()) + (_size(kept) if kept else 0)
    left = shutil.disk_usage(home()).free - need
    if left < FREE_GB << 30:
        return "its copy of %.1f GB would leave %.1f GB of the disk free, less than %d GB" % (need / 2 ** 30, left / 2 ** 30, FREE_GB)
    memory = pool_size.mem_available_mb()
    if memory is not None and memory < MEMORY_MB:
        return "%d MB of memory are free, less than %d MB" % (memory, MEMORY_MB)
    if not shutil.which("bwrap"):
        return "bwrap is not on PATH, and it never runs without its sandbox"
    return ""


def _take(lock, seconds=0.0):
    """Whether the look-ahead's lock is ours, waited for `seconds`."""
    until = time.monotonic() + seconds
    while True:
        try:
            fcntl.flock(lock.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
            return True
        except BlockingIOError:
            if time.monotonic() >= until:
                return False
            time.sleep(0.05)


def _owner(lock):
    lock.seek(0)
    word = lock.read().strip()
    return int(word) if word.isdigit() else 0


def members(run):
    """The pids of every process that works in the look-ahead `run`: its environment names the run's file of told lines."""
    mark = ("%s=%s" % (fault.ENV, notes_of(run))).encode()
    found = []
    for name in os.listdir("/proc"):
        if not name.isdigit() or int(name) == os.getpid():
            continue
        try:
            with open("/proc/%s/environ" % name, "rb") as handle:
                if mark in handle.read().split(b"\0"):
                    found.append(int(name))
        except OSError:
            continue
    return found


def end_members(run):
    """Kill what works in `run`: all it could finish is thrown away."""
    until = time.monotonic() + STOP_S
    while (left := members(run)) and time.monotonic() < until:
        for pid in left:
            with contextlib.suppress(ProcessLookupError):
                os.kill(pid, signal.SIGKILL)
        time.sleep(0.05)


def remove_copy(run):
    base = copy_of(run)
    if os.path.isdir(base):
        end_members(run)
        step_folders._writable(base)
        shutil.rmtree(base)


def clear(spared=None):
    """Every copy an ended look-ahead left but that of `spared`, and the lists but the newest KEEP_LISTS. The caller holds the lock."""
    for at, run in enumerate(runs()):
        if run == spared:
            continue
        remove_copy(run)
        if at >= KEEP_LISTS:
            shutil.rmtree(run)


def _new_run(name, plan):
    run, count = os.path.join(home(), name), 1
    while os.path.exists(run):
        count += 1
        run = os.path.join(home(), "%s-%d" % (name, count))
    os.makedirs(copy_of(run))
    os.makedirs(os.path.join(run, LOGS))
    paths.write_json(os.path.join(run, PLAN), plan)
    return run


def _detach(run, lock, argv):
    env = {name: value for name, value in os.environ.items() if name not in OF_THE_LANDING}
    with open(os.path.join(run, OWN), "w") as log:
        child = subprocess.Popen([*(argv or [sys.executable, "-m", "bake.look_ahead", "look"]), run], cwd=manifest.PROJECT, env=env,
                                 stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT, start_new_session=True,
                                 pass_fds=(lock.fileno(), *step_folders.lock_fds()))
    lock.write("%d\n" % child.pid)
    lock.flush()
    return child


def start(kept, tag, map_path, stopped=False, argv=None):
    """Start the look-ahead of the failed run `kept` detached, or say why there is none. `argv`: the detached process's, before the run
    folder (a test's)."""
    why = pointless(tag, stopped)
    if why:
        say("not started: %s" % why)
        return 0
    os.makedirs(home(), exist_ok=True)
    with open(lock_file(), "a+") as lock:
        if not _take(lock):
            say("not started: another one runs (pid %d)" % _owner(lock))
            return 0
        lock.truncate(0)
        clear()
        why = no_room(kept)
        if why:
            say("not started: %s" % why)
            return 0
        run = _new_run(os.path.basename(os.path.normpath(kept)), {"kept": os.path.realpath(kept), "tag": tag, "map": map_path})
        child = _detach(run, lock, argv)
    say("the steps after %s are looked at in a throwaway copy (pid %d); the next landing or release.sh --run stops it. Its list: %s"
        % (tag, child.pid, os.path.join(run, LIST)))
    return 0


def _package_runs():
    """The landing package that runs or waits here, "" when none does."""
    asked = subprocess.run([os.path.join(manifest.PROJECT, "tools", "godot_slot.sh"), "--package-status"], cwd=manifest.PROJECT,
                           stdin=subprocess.DEVNULL, capture_output=True, text=True)
    return (asked.stdout.strip() or "a landing package runs") if asked.returncode == 0 else ""


def _store_stamp():
    return [[os.path.getsize(path), os.stat(path).st_mtime_ns] for path in _store_files() if os.path.getsize(path)]


def _left_copy(store):
    """(the newest trial's folder whose copy of `store` is still there, "") or (None, why there is none to go on with)."""
    for run in runs():
        plan = paths.read_json(os.path.join(run, PLAN), missing_ok=True, default={})
        if not plan.get("trial") or not os.path.isdir(copy_of(run)):
            continue
        if plan["store"] != store or plan["stamp"] != _store_stamp():
            return None, "the store has moved since the copy in %s was made; start without --go-on" % run
        if not plan.get("copied"):
            return None, "the copy in %s was not finished; start without --go-on" % run
        return run, ""
    return None, "no trial left a copy; start without --go-on"


def _faulty(run):
    """Whether the list of `run` names a step that did not hold."""
    return any(line.startswith("[") and line.split("] ", 1)[1].startswith((RED, CRASHED, LEFT)) for line in _lines(os.path.join(run, LIST)))


def _refused(why):
    say("trial refused: %s" % why)
    return REFUSED


def trial(map_path, go_on=False, argv=None, busy=_package_runs):
    """The steps of the checkout's bake, run in a copy of the store before any bake (module doc). `argv`, `busy`: a test's."""
    why = busy()
    if why:
        return _refused(why)
    strange = sorted(set(manifest.knobs()) - {step_record.SEED})
    if strange:
        return _refused("%s set in the environment, a bake has none of it" % " ".join(strange))
    if not _store_files():
        return _refused("no piece store at %s (--store=FILE)" % paths.bake_store())
    os.makedirs(home(), exist_ok=True)
    with open(lock_file(), "a+") as lock, open(step_folders.lock_path(), "a") as bake:
        if not _take(lock):
            return _refused("another look-ahead or trial runs (pid %d)" % _owner(lock))
        lock.truncate(0)
        if not _take(bake):
            return _refused("a bake runs")
        store, left = os.path.realpath(paths.bake_store()), None
        if go_on:
            left, why = _left_copy(store)
            if why:
                return _refused(why)
        clear(spared=left)
        why = no_room(copied=bool(left))
        if why:
            return _refused(why)
        plan = {"trial": True, "kept": None, "tag": steps()[0], "map": map_path, "store": store, "stamp": _store_stamp(), "copied": False}
        run = _new_run(time.strftime("trial-%Y%m%d-%H%M%S"), plan)
        if left:
            step_folders._writable(copy_of(run))
            os.rmdir(copy_of(run))
            os.rename(copy_of(left), copy_of(run))
            paths.write_json(os.path.join(run, PLAN), dict(plan, copied=True))
        child = _detach(run, lock, argv)
    say("trial of the woken steps in a throwaway copy (pid %d); a landing or a bake stops it. Its list: %s" % (child.pid, os.path.join(run, LIST)))
    try:
        code = child.wait()
    except KeyboardInterrupt:
        child.terminate()
        code = child.wait()
    print("\n".join(_lines(os.path.join(run, LIST))), flush=True)
    return code or int(_faulty(run))


def stop():
    """End the look-ahead that runs, if any, and remove every copy. The exit code: 1 when one could not be ended."""
    if not os.path.isdir(home()):
        return 0
    with open(lock_file(), "a+") as lock:
        if not _take(lock):
            pid = _owner(lock)
            if pid:
                with contextlib.suppress(ProcessLookupError):
                    os.kill(pid, signal.SIGTERM)
            if not _take(lock, STOP_S):
                pid = _owner(lock)
                if pid:
                    with contextlib.suppress(ProcessLookupError):
                        os.kill(pid, signal.SIGKILL)
                if not _take(lock, STOP_S):
                    say("the one that runs (pid %d) could not be ended" % pid)
                    return 1
            say("stopped (pid %d); what it saw is in %s" % (pid, os.path.join(home(), "*", LIST)))
        clear()
    return 0


def _copy_all(plan, run):
    """The store and the kept run into the run's copy, byte by byte: neither is opened as a store. A trial that goes on has them already."""
    if not plan.get("copied"):
        os.makedirs(copy_of(run, "store"))
        for path in _store_files():
            subprocess.run(["cp", "--reflink=auto", path, copy_of(run, "store", "pieces.sqlite" + path[len(paths.bake_store()):])], check=True)
    if plan["kept"]:
        subprocess.run(["cp", "-a", "--reflink=auto", plan["kept"], work_of(run)], check=True)
    else:
        os.makedirs(work_of(run), exist_ok=True)
    for name in ("tmp", "pools", "runs", "over"):
        if os.path.isdir(copy_of(run, name)):
            step_folders._writable(copy_of(run, name))
            shutil.rmtree(copy_of(run, name))
        os.makedirs(copy_of(run, name))
    peaks = pool_size.record_path()
    if peaks and os.path.isfile(peaks):
        shutil.copy(peaks, copy_of(run, "pools", "worker-peaks.json"))
    with open(notes_of(run), "w"):
        pass


def environment(run):
    """What the steps of the look-ahead see: every path they write lies in the copy."""
    return dict(os.environ, MUME_BAKE_STORE=copy_of(run, "store", "pieces.sqlite"), MUME_BAKE_RUNS=copy_of(run, "runs"),
                BAKE_POOL_PEAKS=copy_of(run, "pools", "worker-peaks.json"), SCRATCH=copy_of(run, "tmp"), TMPDIR=copy_of(run, "tmp"),
                BAKE_LOOK_AHEAD=notes_of(run), **{step_record.SEED: "0"})


def sandbox(run, command):
    """`command` in the look-ahead's one bwrap (module doc)."""
    args = [*SANDBOX, "--dev-bind", "/dev", "/dev", "--tmpfs", "/dev/shm", "--proc", "/proc", "--bind", run, run]
    common = paths.common_dir()
    slots = os.environ.get("GODOT_SLOT_DIR") or (os.path.join(common, pool_size.SLOTS) if common else "")
    if slots:
        os.makedirs(slots, exist_ok=True)
        args += ["--bind", os.path.realpath(slots), os.path.realpath(slots)]
    for name, folder in (("godot", os.path.join(manifest.PROJECT, ".godot")), ("cache", paths.cache())):
        if not os.path.isdir(folder):
            continue
        over = [copy_of(run, "over", name, part) for part in ("up", "work")]
        for path in over:
            os.makedirs(path)
        args += ["--overlay-src", os.path.realpath(folder), "--overlay", *over, os.path.realpath(folder)]
    return ["nice", "-n", paths.nice(), *args, "--chdir", manifest.PROJECT, "--", *command]


def _on_stop(_signum, _frame):
    raise Stopped


def _add(run, line):
    with open(os.path.join(run, LIST), "a", encoding="utf-8") as handle:
        handle.write(line + "\n")


def _tell_coordinator(run):
    with open(os.path.join(run, LIST), encoding="utf-8") as handle:
        ends = [line for line in handle.read().splitlines() if line.startswith(("ended: ", "the checkout ", "the look-ahead "))]
    subprocess.run([os.path.join(manifest.PROJECT, "tools", "status.py"), "say", "--to=coordinator",
                    "Look-ahead after the red bake %s: %s. Its list: %s" % (os.path.basename(run), "; ".join(ends), os.path.join(run, LIST))],
                   cwd=manifest.PROJECT, check=False)


def _checkout():
    """What the checkout holds: its commit and every file changed since, with its time."""
    def git(*words):
        return subprocess.run(["git", "--no-optional-locks", *words], cwd=manifest.PROJECT, capture_output=True, text=True).stdout
    changed = git("status", "--porcelain", "-z", "--untracked-files=no").split("\0")
    files = [os.path.join(manifest.PROJECT, line[3:]) for line in changed]
    return git("rev-parse", "HEAD"), changed, [os.stat(path).st_mtime_ns if os.path.isfile(path) else 0 for path in files]


def _hear_no_stop():
    for signum in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(signum, signal.SIG_IGN)


def look(run, inside=None, commands=None, tell=_tell_coordinator):
    """The detached look-ahead of `run`: the copy under the bake lock it inherited, then the steps in the sandbox. `inside` (the sandbox's argv),
    `commands` ({tag: argv}) and `tell` are a test's."""
    plan_file = os.path.join(run, PLAN)
    plan, keep = paths.read_json(plan_file), False
    for signum in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(signum, _on_stop)
    try:
        before = _checkout()
        _copy_all(plan, run)
        plan["copied"] = True
        for held in step_folders.lock_fds():
            os.close(held)
        plan["commands"] = commands if commands is not None else step_folders.release_commands(work_of(run), plan["map"])
        paths.write_json(plan_file, plan)
        child = subprocess.Popen(sandbox(run, inside or [sys.executable, "-m", "bake.look_ahead", "inside", run]), cwd=manifest.PROJECT,
                                 env=environment(run), stdin=subprocess.DEVNULL)
        code = child.wait()
        _hear_no_stop()
        if _checkout() != before:
            _add(run, "the checkout changed meanwhile: a step may have read other code or data than the bake")
        if code:
            _add(run, "the look-ahead itself broke (exit %d, %s); the steps after the last one above were not looked at" % (code, os.path.join(run, OWN)))
        if not plan.get("trial"):
            tell(run)
        keep = bool(plan.get("trial")) and not code and _faulty(run)
        return code
    except Stopped:
        _hear_no_stop()
        end_members(run)
        _add(run, "stopped: a landing or a bake started; the steps after the last one above were not looked at")
        return 128 + signal.SIGTERM
    except Exception as error:
        _hear_no_stop()
        end_members(run)
        _add(run, "the look-ahead itself broke: %s" % error)
        if not plan.get("trial"):
            tell(run)
        raise
    finally:
        _hear_no_stop()
        if keep:
            end_members(run)
        else:
            remove_copy(run)


class List:
    """The list as it grows: one entry a step, the whole file written anew after each."""

    def __init__(self, run, plan):
        self.path = os.path.join(run, LIST)
        failed = paths.read_json(os.path.join(work_of(run), step_folders.FAILED), missing_ok=True, default={})
        self.lines = ["A trial of the steps at %s, before any bake." % step_folders._commit(),
                      "It ran in a throwaway copy of %s; nothing was placed, pushed or kept but this list." % plan["store"], ""] if plan.get("trial") else [
                      "The look-ahead of the bake that stopped at step %s (%s), %s." % (plan["tag"], failed.get("title", ""), failed.get("commit", "")),
                      "It ran in a throwaway copy: the store and %s are as the bake left them, and the resume starts at step %s." % (plan["kept"], plan["tag"]), ""]
        self.count = {}
        self.write()

    def write(self):
        with open(self.path + ".next", "w", encoding="utf-8") as handle:
            handle.write("\n".join(self.lines) + "\n")
        os.replace(self.path + ".next", self.path)

    def add(self, tag, state, lines=(), follows=False, note=""):
        self.count.setdefault(state, []).append(tag)
        self.lines.append("[%s] %s%s%s" % (tag, state, ": " + note if note else "", " (may follow from the first)" if follows else ""))
        self.lines += ["    " + line for line in lines]
        self.write()

    def note(self, line):
        self.lines += [line, ""]
        self.write()

    def end(self):
        self.lines += ["", "ended: " + "; ".join("%s %s" % (state, " ".join(tags)) for state, tags in self.count.items())]
        self.write()


HELD, KEPT, RED, CRASHED, LEFT = "held", "kept", "RED", "CRASHED", "left out"


def _lines(path):
    if not os.path.isfile(path):
        return ["no log at %s" % path]
    with open(path, encoding="utf-8", errors="replace") as handle:
        return handle.read().splitlines()


def nested():
    """Whether a sandbox works inside this one: a Godot step runs in its own (step_folders.isolated())."""
    return subprocess.run([*SANDBOX, "--proc", "/proc", "--dev", "/dev", "--tmpfs", "/dev/shm", "true"], stdin=subprocess.DEVNULL).returncode == 0


def _judge_present(work, tag, command, lost):
    """The verify `tag` over what is there: in/ holds the files of the steps that ran, the rest is named to it. Its exit code, or None where even
    the world's own record is missing."""
    base = step_folders.folder(work, tag)
    into, tmp = os.path.join(base, "in"), os.path.join(base, "tmp")
    links = step_folders.links(tag)
    absent = sorted(name for name, producer in links.items() if producer in lost)
    if "world.json" in absent:
        return None
    step_folders.remove(work, tag)
    for path in (into, tmp):
        os.makedirs(path)
    committed = step_folders.data_links(tag)
    for name, producer in links.items():
        if producer not in lost:
            os.symlink(committed[name] if producer == step_folders.DATA else os.path.join(work, producer, "out", name), os.path.join(into, name))
    unwritten = sorted(set(step_folders.kind_reads(tag)) & {kind for step in lost for kind in step_folders.kind_writes(step)})
    argv = [word for word in command if not word.startswith("--out=")] + ["--absent", *absent]
    argv += ["--unwritten", *unwritten] if unwritten else []
    env = dict(os.environ, BAKE_STEP_SCRATCH=tmp, TMPDIR=tmp, SCRATCH=tmp, MUME_MAP=step_folders._selected_map(command, work))
    with open(os.path.join(base, step_folders.LOG), "w") as log:
        return step_folders.wait_stopping(step_folders.start_step(argv, env=env, stdout=log, stderr=subprocess.STDOUT, cwd=manifest.PROJECT))


def checks(map_path):
    """{name: argv} of what release.sh asks before step 1 and the merge decides."""
    python = [sys.executable]
    return {"map-lineage": [*python, "tools/preflight.py", "map-lineage", "--map=" + map_path],
            "map-bound": [*python, "tools/preflight.py", "map-bound", "--map=" + map_path],
            "found-fresh": [*python, "-m", "bake.layout_py.found_fresh", "--map=" + map_path]}


def _take_over(work, map_path):
    """Name the trial's map in the done.json `work` took over from the store's last good run, whose map lay elsewhere: a step's sources compare
    what the maps hold. Returns why nothing was taken over, "" when something was."""
    held = piece_store.Store(paths.bake_store(), create=False)
    try:
        row = held.db.execute("SELECT value FROM meta WHERE name='last_good'").fetchone()
    finally:
        held.close()
    if not row:
        return "the store names no last good run"
    begun = os.path.join(row[0], ".store", "begin.json")
    if not os.path.isfile(begun):
        return "the store's last good run %s is not on this machine" % row[0]
    before = paths.read_json(begun)["map"]
    found = False
    for tag in steps():
        done = step_folders._done_record(work, tag)
        if not done:
            continue
        found = True
        argv = [map_path if word == before else "--map=" + map_path if word == "--map=" + before else word for word in done["argv"]]
        if argv != done["argv"]:
            paths.write_json(os.path.join(step_folders.folder(work, tag), step_folders.DONE), dict(done, argv=argv), sort_keys=True)
    return "" if found else "no step of the store's last good run %s could be taken over" % row[0]


def _begin_trial(plan, work, found, begin, asked):
    """The checks before step 1 and the begin of a release in the copy. Whether the steps can run."""
    for name, argv in asked.items():
        ended = subprocess.run(argv, cwd=manifest.PROJECT, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        if ended.returncode:
            found.add(name, RED, ended.stdout.splitlines()[-TAIL:], note="release.sh would refuse before step 1")
        else:
            found.add(name, HELD)
    fresh = not os.path.isdir(work) or not os.listdir(work)
    try:
        begin(work, plan["map"])
        why = _take_over(work, plan["map"]) if fresh else ""
    except (Exception, SystemExit) as error:
        found.add("begin", CRASHED, ["%s: %s" % (type(error).__name__, error)], note="the bake would end before step 1; no step was looked at")
        return False
    if why:
        found.note("Every step runs, not only the woken ones: %s." % why)
    return True


def inside(run, begin=step_folders._begin, asked=None):
    """The steps from the red one on, in the copy (module doc)."""
    from bake.shared import code_ran
    plan = paths.read_json(os.path.join(run, PLAN))
    work, first, commands = work_of(run), plan["tag"], plan["commands"]
    known = steps()
    found = List(run, plan)
    alone = bool(plan.get("trial"))
    lost, tainted, told, sandboxed = set(), set() if alone else {first}, set(), None
    if alone and not _begin_trial(plan, work, found, begin, checks(plan["map"]) if asked is None else asked):
        found.end()
        return 0

    def log_of(tag):
        path = os.path.join(step_folders.folder(work, tag), step_folders.LOG)
        kept = os.path.join(run, LOGS, "step%s.log" % tag)
        if os.path.isfile(path):
            shutil.copyfile(path, kept)
        return kept

    def crashed(tag, lines, follows, note):
        lost.add(tag)
        tainted.add(tag)
        found.add(tag, CRASHED, lines, follows, note)

    with code_ran.source_cache(work):
        for tag in known[known.index(first):]:
            code, command, needs = step_folders._code(tag), commands[tag], sources(tag)
            missing = [step for step in known if step in needs & lost]
            follows = (alone or tag != first) and bool(needs & tainted)
            judge = code.entry == step_folders.VERIFY
            if tag == first and tag not in TOLD and not alone:
                crashed(tag, _lines(log_of(tag))[-TAIL:], False, "the bake's own failure, not run again")
                continue
            if missing and not judge:
                lost.add(tag)
                tainted.add(tag)
                found.add(tag, LEFT, note="it reads what %s never made" % " ".join(missing))
                continue
            if not missing and not step_folders.why_not(work, tag, command):
                found.add(tag, KEPT, note="nothing it reads changed, not run" if alone else "done before the bake stopped, not run")
                continue
            if step_folders.uses_godot(code, command):
                sandboxed = nested() if sandboxed is None else sandboxed
                if not sandboxed:
                    lost.add(tag)
                    tainted.add(tag)
                    found.add(tag, LEFT, note="Godot's sandbox does not work inside the look-ahead's on this machine")
                    continue
            with open(notes_of(run), "w"):
                pass
            began = time.monotonic()
            say("step %s" % tag)
            broke = []
            try:
                status = _judge_present(work, tag, command, lost) if missing else step_folders.run(tag, work, command)
            except Exception as error:
                status, broke = 1, ["%s: %s" % (type(error).__name__, error)]
            if status is None:
                found.add(tag, LEFT, note="it judges the world %s never made" % " ".join(missing))
                continue
            log = log_of(tag)
            if missing and status == fault.NONE_JUDGED:
                lost.add(tag)
                found.add(tag, LEFT, note="each of its checks needs what %s never made" % " ".join(missing))
                continue
            words = _lines(log)
            lines = [line for line in words if line.startswith("FAIL: ")] if judge else fault.told(notes_of(run))
            judged = judge and bool(lines) and (bool(missing) or (tag == known[-1] and not any(line.startswith("Traceback ") for line in words)))
            new = [line for line in lines if line not in told]
            told.update(lines)
            note = "%.0f s, %s" % (time.monotonic() - began, log)
            if missing:
                lost.add(tag)
                note += "; what %s never made is not judged" % " ".join(missing)
            if status and not judged:
                crashed(tag, new + broke + words[-TAIL:], follows, "exit %d, %s" % (status, note))
            elif lines:
                tainted.add(tag)
                found.add(tag, RED, new or ["nothing the earlier verify did not say"], follows, note)
            else:
                if follows:
                    tainted.add(tag)
                found.add(tag, HELD, note=note)
    found.end()
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    one = sub.add_parser("start")
    for name in ("kept", "tag", "map"):
        one.add_argument("--" + name, required=True)
    one.add_argument("--stopped", action="store_true")
    before = sub.add_parser("trial")
    before.add_argument("--store")
    before.add_argument("--map")
    before.add_argument("--go-on", action="store_true")
    sub.add_parser("stop")
    for name in ("look", "inside"):
        sub.add_parser(name).add_argument("run")
    a = parser.parse_args(argv)
    if a.what == "start":
        return start(a.kept, a.tag, a.map, a.stopped)
    if a.what == "trial":
        if a.store:
            os.environ[paths.STORE_ENV] = os.path.abspath(a.store)
        return trial(a.map or paths.map_path(), a.go_on)
    if a.what == "stop":
        return stop()
    return look(a.run) if a.what == "look" else inside(a.run)


if __name__ == "__main__":
    sys.exit(main())
