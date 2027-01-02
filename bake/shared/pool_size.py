"""How many processes a bake pool may run: the bake's one memory rule (PERF.2). Every pool asks it: the piece runner's pools (imap, as_done,
start, in_order), the planes tiles and the cave shell.

workers_for(step): the processes wanted (BAKE_PIECE_WORKERS in the environment, else BAKE_JOBS of machine.conf, all cores by default),
capped by memory: MemAvailable less the pool's reserve (RESERVE_MB) and less the growth promised in
godot_slot.sh's ledger (<git common dir>/godot-slots or GODOT_SLOT_DIR, bake/shared/slot_charge.py owed(live())): each running Godot's
charge and each other live pool's promise less what it holds now, over the step's worker charge. The charge is the step's floor (FLOOR_MB,
else DEFAULT_MB) or, where larger, what a worker of the step was measured to take, with MARGIN. The record holds two kinds of number:
- the most a worker of the step ever took. It only rises. It counts for every step but those of FALLING: pools that share a name between
  passes, count parts or batches (piece_runner.parts(), ctx.pmap()) or give no count, so that nobody can tell a small run from a full one.
- for a step of FALLING, the runs since its third last full one (KEPT) as [items, peak]; the largest of these peaks counts, so it may fall.
  A run is full when it had at least half the items of the largest kept run. A smaller one pushes none out and can only raise the number.
  Where the record knows no run of at least half the items now asked, the pool gets at most two workers, and one where two do not fit at
  the charge.
A one-worker pool notes nothing: what its parent wrote since the fork would count as the worker's own. A damaged entry counts as none and
prints a line. Measurements are read and kept only where BAKE_POOL_PEAKS names the record (a release bake, bake/release.sh); a test, a trial
or a single step sizes by the floors. There a pool that forked prints its items, workers, seconds and peak (worker_peak_mb()) as it ends.

A pool, once sized, promises its growth in the ledger (promised(): its workers times their charge) until it ends, so godot_slot.sh's admit
counts it and no Godot is admitted into memory a pool was promised, and a pool sized beside it counts it too. A test run promises only into a
ledger GODOT_SLOT_DIR names (in_test_run(): this process or one it descends from runs a test runner), so no test writes the real one. Two steps of
a release may run at once (BAKE_STEPS): each pool is sized and its promise written under one lock (sizing()), so two pools sized in the same
instant never take the same free memory, the later one counts the earlier one's promise. The rule moves the count only:
a pool's values are the same bytes for any count (FEAT.107), so it decides none of the bake's output (bake/folders.json `runner`).
"""
from __future__ import annotations

import fcntl
import json
import math
import os
import tempfile
import time
from contextlib import contextmanager

from bake.shared import paths

FLOOR_MB = {
    "side_first": 400,
    "side_laid": 400,
    "frame_land": 300,
    "frame_storeys": 600,
    "world_storeys": 3200,
    "people": 200,
    "props": 400,
    "layout_rooms": 400,
    "layout_grounds": 650,
    "game_rows": 150,
    "pmap": 1000,
    "rooms": 200,
    "far_levels": 200,
    "far_packed": 200,
    "edges": 1110,
    "cave_shell": 3000,
    "planes_tiles": 1000,
    "planes_windows": 1000,
    "surface_tiles": 1500,
    "way_ends": 700,
    "land_sides": 1700,
    "coarse_bodies": 2300,
    "land_keep.stamp": 1000,
    "land_keep.surface": 1900,
}
FALLING = frozenset(("edges", "rooms", "side_first", "side_laid", "frame_land", "frame_storeys", "surface_tiles", "mountain", "mouth_land",
                     "word_cliffs", "planes_records", "solve_regions", "cover_field", "paint_tiles"))
DEFAULT_MB = 1000
MARGIN = 1.15
RESERVE_MB = 3000
ENV = "BAKE_PIECE_WORKERS"
RECORD_ENV = "BAKE_POOL_PEAKS"
SLOTS = "godot-slots"
COUNT_SHARE = 0.02
KEPT = 3
RUNS = "runs"
_SHARED = {}
_SWAPPED = {}
_POOLS = {}
_TOLD = set()


def mem_available_mb():
    try:
        with open("/proc/meminfo") as f:
            for line in f:
                if line.startswith("MemAvailable:"):
                    return int(line.split()[1]) // 1024
    except OSError:
        pass
    return None


def _swapped_kb():
    try:
        with open("/proc/self/status") as f:
            return next(int(line.split()[1]) for line in f if line.startswith("VmSwap:"))
    except (OSError, ValueError, StopIteration):
        return None


def note_swapped():
    """Notes what of this process is swapped out now, just before it forks workers: worker_peak_mb() leaves it out of theirs."""
    swapped = _swapped_kb()
    if swapped is not None:
        _SWAPPED[os.getpid()] = swapped


def worker_peak_mb():
    """The most this process held of its own pages, MB: its resident high-water mark and what it has swapped out, less the pages it shares, its
    parent's above all, and less the shared pages the kernel swapped out since the fork (what was out before it, promised() notes, is in no
    worker's mark). It errs high: the kernel tells shared swap only as Swap - SwapPss, so with n workers up to one part in n + 1 of it counts,
    and a page of its own that was swapped out may count twice. A pool's worker asks after every task, however short, and counting the
    shared pages walks every page it holds: they are counted again only when COUNT_SHARE of the time since the last count pays for it, and
    what the worker copied from its parent or had swapped out since then is missing until it is.
    Never ask as a pool ends: a page the parent wrote since the fork is held by the workers alone, and the last of them alive would count it
    as its own."""
    pid, began = os.getpid(), time.monotonic()
    shared_kb, due = _SHARED.get(pid, (0, began))
    try:
        if began >= due:
            with open("/proc/self/smaps_rollup") as f:
                rows = {line.split()[0]: int(line.split()[1]) for line in f if line.startswith(("Shared_", "Swap"))}
            own_kb = rows.get("SwapPss:", 0)
            out_kb = rows.get("Swap:", 0) - own_kb
            shared_kb = rows["Shared_Clean:"] + rows["Shared_Dirty:"] + max(0, out_kb - _SWAPPED.get(os.getppid(), out_kb)) - own_kb
            _SHARED[pid] = shared_kb, began + (time.monotonic() - began) / COUNT_SHARE
        with open("/proc/self/status") as f:
            most = next(int(line.split()[1]) for line in f if line.startswith("VmHWM:"))
    except (OSError, ValueError, KeyError, StopIteration):
        return 0
    return max(0, most - shared_kb) // 1024


def jobs():
    value = os.environ.get(ENV, "")
    if not value.isdigit():
        value = paths.machine("BAKE_JOBS", "")
    return max(1, int(value)) if value.isdigit() else (os.cpu_count() or 1)


def slot_dir():
    """godot_slot.sh's ledger folder: GODOT_SLOT_DIR, else <git common dir>/godot-slots; '' outside git."""
    named = os.environ.get("GODOT_SLOT_DIR", "")
    if named:
        return named
    common = paths.common_dir()
    return os.path.join(common, SLOTS) if common else ""


def owed_mb():
    """What the running Godots and the other live pools may still grow, MB (their charges and promises less what they hold now)."""
    folder = slot_dir()
    if not folder or not os.path.isdir(folder):
        return 0
    from bake.shared import slot_charge
    return int(slot_charge.owed(slot_charge.live(folder)) * 1024)


def record_path():
    """The record of measured worker peaks: BAKE_POOL_PEAKS, '' when none is named."""
    return os.environ.get(RECORD_ENV, "")


def _damaged(name):
    """Says once a process that `name` of the record cannot be read and counts as not there."""
    if name not in _TOLD:
        _TOLD.add(name)
        print("bake pools: %s of worker-peaks.json is damaged and counts as no record" % name, flush=True)


def _peaks(record):
    try:
        with open(record, encoding="utf-8") as handle:
            data = json.load(handle)
    except OSError:
        return {}
    except ValueError:
        data = None
    if isinstance(data, dict):
        return data
    _damaged("the whole")
    return {}


def _number(value):
    return isinstance(value, (int, float)) and 0 < value < math.inf


def _most(data, step):
    """The most a worker of `step` ever took, MB: all that a checkout from before RUNS reads; 0 when nothing is known."""
    if step not in data:
        return 0
    if _number(data[step]):
        return int(data[step])
    _damaged(step)
    return 0


def _runs(data, step):
    """The kept runs of `step` as [items, peak MB], oldest first."""
    runs = data.get(RUNS, {})
    row = runs.get(step, []) if isinstance(runs, dict) else None
    if isinstance(row, list) and all(isinstance(run, list) and len(run) == 2 and all(map(_number, run)) for run in row):
        return row
    _damaged("%s.%s" % (RUNS, step))
    return []


def _change(record, change):
    """change(data) on the record under its lock, and the record written again when that returns True."""
    folder = os.path.dirname(record)
    os.makedirs(folder, exist_ok=True)
    with open(record + ".lock", "a", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        data = _peaks(record)
        if not change(data):
            return
        handle, temporary = tempfile.mkstemp(dir=folder, prefix=".peaks.")
        with os.fdopen(handle, "w", encoding="utf-8") as out:
            json.dump(data, out, indent=0, sort_keys=True)
        os.replace(temporary, record)


def worker_mb(step):
    """What one worker of `step` is charged, MB: its floor, or what one was measured to take (module doc) with MARGIN where that is more."""
    data = _peaks(record_path()) if record_path() else {}
    peak = max((run[1] for run in _runs(data, step)), default=0) if step in FALLING else _most(data, step)
    return max(FLOOR_MB.get(step, DEFAULT_MB), int(math.ceil(peak * MARGIN)))


def note_peak(step, peak_mb):
    """Keeps a pool's measured worker peak for `step` (the pool's parent, after the pool) by the module's rule, in the named record only. The
    items and workers are those the pool asked workers_for() and promised() with."""
    record, pool = record_path(), _POOLS.get(step, {})
    if not record:
        return
    peak, count, n = int(peak_mb), pool.get("count"), pool.get("workers")
    if n:
        print("bake pool %s: %s items on %d workers in %.1f s, a worker's peak %d MB" % (
            step, "?" if count is None else count, n, time.monotonic() - pool["began"], peak), flush=True)
    if n == 1 or peak <= 0:
        return

    def change(data):
        rises = peak > _most(data, step)
        if rises:
            data[step] = peak
        if step not in FALLING or not count:
            return rises
        last = [*_runs(data, step), [count, peak]]
        full = [at for at, (items, _peak) in enumerate(last) if 2 * items >= max(run[0] for run in last)]
        if not isinstance(data.get(RUNS), dict):
            data[RUNS] = {}
        data[RUNS][step] = last[full[-KEPT]:] if len(full) >= KEPT else last
        return True
    _change(record, change)


def workers_for(step, count=None, want=None, reserve=RESERVE_MB):
    """The processes of `step`'s pool with `count` keys: `want` (else jobs()), capped by the memory rule with `reserve` MB kept free and by
    the keys (at least 1), and to two while a named record knows no run of the step near this size (module doc). BAKE_PIECE_WORKERS in the
    environment is taken as it is (the proofs: N=1, 4, 12)."""
    returned()
    pool = _POOLS.setdefault(step, {})
    pool["count"] = count
    if os.environ.get(ENV, "").isdigit():
        n = int(os.environ[ENV])
        return max(1, min(n, count if count is not None else n))
    n = want if want else jobs()
    if count is not None:
        n = max(1, min(n, count))
    if step in FALLING and record_path() and not any(2 * items >= (count or math.inf) for items, _peak in _runs(_peaks(record_path()), step)):
        n = min(n, 2)
    free = mem_available_mb()
    if free is None:
        return max(1, n)
    return max(1, min(n, (free - reserve - owed_mb()) // worker_mb(step)))


def fits(step):
    """Whether the memory rule sees room for one process of `step` beside this one's work. BAKE_PIECE_WORKERS=1 says no."""
    returned()
    if os.environ.get(ENV, "").isdigit():
        return int(os.environ[ENV]) > 1
    free = mem_available_mb()
    return free is None or free - RESERVE_MB - owed_mb() >= worker_mb(step)


_PROMISES = {}
_LONE = {}
TEST_RUNNERS = ("unittest", "pytest", "python_test_timeout")
_TEST_RUN = {}


def in_test_run():
    """Whether this process or one of its ancestors runs a test runner (python -m unittest, pytest, tools/python_test_timeout.py): asked
    once a process."""
    pid = os.getpid()
    if pid not in _TEST_RUN:
        found, at = False, pid
        while at > 1 and not found:
            try:
                with open("/proc/%d/cmdline" % at, "rb") as handle:
                    words = handle.read().split(b"\0")
                with open("/proc/%d/stat" % at, "rb") as handle:
                    at = int(handle.read().rsplit(b") ", 1)[1].split()[1])
            except (OSError, IndexError, ValueError):
                break
            found = any(part in TEST_RUNNERS for word in words for part in os.path.basename(word.decode(errors="replace")).split("."))
        _TEST_RUN[pid] = found
    return _TEST_RUN[pid]


def _ledger():
    """The ledger folder this process may promise into, '' for none."""
    folder = slot_dir()
    return folder if folder and (os.environ.get("GODOT_SLOT_DIR") or not in_test_run()) else ""


@contextmanager
def sizing():
    """`with sizing(): n = workers_for(...); promise = promised(step, n)`: no other pool is sized and no Godot admitted in between, for
    godot_slot.sh decides a start under the same lock. The fork comes after it."""
    folder = _ledger()
    if not folder:
        yield
        return
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, "start.lock"), "a", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            yield
        finally:
            fcntl.flock(lock, fcntl.LOCK_UN)


def _write_promise(folder):
    """The ledger's one file of this process: the sum of what it promises now, since what a promise holds is counted over all its descendants."""
    from bake.shared import slot_charge
    pid = os.getpid()
    name, mine = "pool.%d.1" % pid, _PROMISES.get((pid, folder))
    if mine:
        slot_charge.promise(folder, name, pid, sum(mine.values()))
    else:
        slot_charge.withdraw(folder, name)


class promised:
    """`with promised(step, n):` (or end()): the pool's promise of n workers at the step's charge in the ledger while it runs. Made just before
    the fork: it notes what of this process is swapped out then (worker_peak_mb()), and the pool's workers and start (note_peak()).
    `beside`: {step: workers} of pools this process runs at the same time. All that one process promises at a time is one sum in the ledger
    (_write_promise())."""
    ALONE = 1

    def __init__(self, step, n, beside=None):
        pools = {step: n, **(beside or {})}
        for name, workers in pools.items():
            _POOLS.setdefault(name, {}).update(workers=workers, began=time.monotonic())
        note_swapped()
        self.folder, self.owner, self.at = _ledger(), os.getpid(), 0
        if self.folder and sum(pools.values()) > self.ALONE:
            mine = _PROMISES.setdefault((self.owner, self.folder), {})
            self.at = max(mine, default=0) + 1
            mine[self.at] = sum(workers * worker_mb(name) for name, workers in pools.items()) / 1024.0
            _write_promise(self.folder)

    def end(self):
        if self.at and self.owner == os.getpid():
            del _PROMISES[self.owner, self.folder][self.at]
            self.at = 0
            _write_promise(self.folder)

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.end()
        return False


class lone(promised):
    """The promise of the one process of `step` that this one goes on beside (bake/shared/beside.py), promised though it is one. over(): that
    process, a multiprocessing one with the connection its answer (whole, value, seconds, peak) comes through, or a Popen without one. answer():
    waits for its end; the promise ends there, or before that at the step's next pool (returned())."""
    ALONE = 0

    def __init__(self, step):
        super().__init__(step, 1)
        self.step, self.process, self.conn, self.got, self.how, self.failed = step, None, None, None, "", ""

    def over(self, process, conn=None):
        self.process, self.conn = process, conn
        _LONE[self] = os.getpid()

    def done(self):
        return self.conn.poll() if self.conn is not None else self.process.poll() is not None

    def _receive(self):
        if self.conn is None:
            code = self.process.wait()
            self.got, self.how, self.failed = (None,), "a process of its own", "its process ended with code %s" % code if code else ""
            return
        try:
            whole, value, seconds, peak = self.conn.recv()
        except (EOFError, OSError):
            self.process.join()
            self.got, self.failed = (None,), "its process ended with code %s and gave no answer" % self.process.exitcode
            return
        self.process.join()
        self.got, self.how, self.failed = (value,), "%.1fs of its own, peak %d MB" % (seconds, peak), "" if whole else value

    def answer(self):
        """(fn's value, how it ran); RuntimeError by the step's name where it failed."""
        if self.got is None:
            self._receive()
            self._over()
        if self.failed:
            raise RuntimeError("%s, beside the step, failed: %s" % (self.step, self.failed))
        return self.got[0], self.how

    def kill(self):
        try:
            self.process.kill()
            self.process.join() if self.conn is not None else self.process.wait()
        finally:
            self._over()

    def _over(self):
        _LONE.pop(self, None)
        self.end()


def returned():
    """Before a pool is sized: each process beside this one (lone) that is done is received, so its memory is no longer promised. One that failed
    raises here. All of it stands in this file, which no code set holds: when a process ends is no part of what a step runs."""
    for part in [part for part, owner in _LONE.items() if owner == os.getpid()]:
        if part.done():
            part.answer()
