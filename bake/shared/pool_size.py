"""How many processes a bake pool may run: the bake's one memory rule (PERF.2). Every pool asks it: the piece runner's pools (imap, as_done,
start, in_order), the planes tiles and the cave shell.

workers_for(step): the processes wanted (BAKE_PIECE_WORKERS in the environment, else BAKE_JOBS of machine.conf, all cores by default),
capped by memory: MemAvailable less the pool's reserve (RESERVE_MB; the cave shell keeps GODOT_SLOT_GB) and less the growth promised in
godot_slot.sh's ledger (<git common dir>/godot-slots or GODOT_SLOT_DIR, bake/shared/slot_charge.py owed(live())): each running Godot's
charge and each other live pool's promise less what it holds now, over the step's worker charge. The charge is the step's floor (FLOOR_MB:
the charge it had before this rule, else DEFAULT_MB) or, where larger, what a worker of the step was measured to take, with MARGIN: the
largest of its runs since the third last full one (KEPT, _measured()), and until three are known the most ever measured.
A run is full when a worker's share of the items was at least half of the largest share among those runs, so a run with few items lowers
nothing, nor does one on many workers after one on few (their shares and peaks are smaller). A pool whose workers would get more than one and a half
times the largest share known is charged the most ever measured. A one-worker pool notes nothing: what its parent wrote since the fork
would count as the worker's own. So a number that keeps its pool at one worker is tried: after KEPT such full runs the next gets two workers,
if two fit at the floor with the reserve kept and at the number in all the memory that is free, and so does each run after it while
they take less (_tried()). A pool that gives no item count
(the cave shell, the planes tiles) only raises its number.
Measurements are read and kept only where BAKE_POOL_PEAKS names the record (a release bake, bake/release.sh); a test, a trial or a single
step sizes by the floors. A worker's peak is the high-water mark of its own pages (worker_peak_mb()). Where the record is named, a pool that forked prints its items, workers, seconds and peak as it ends.

A pool, once sized, promises its growth in the ledger (promised(): its workers times their charge) until it ends, so godot_slot.sh's admit
counts it and no Godot is admitted into memory a pool was promised, and a pool sized beside it counts it too. A test run promises only into a
ledger GODOT_SLOT_DIR names (in_test_run(): this process or one it descends from runs a test runner), so no test writes the real one. The rule moves the count only:
a pool's values are the same bytes for any count (FEAT.107), so it decides none of the bake's output (bake/folders.json `runner`).
"""
from __future__ import annotations

import fcntl
import json
import math
import os
import tempfile
import time

from bake.shared import paths

FLOOR_MB = {
    "side_first": 400,
    "side_laid": 400,
    "frame_land": 300,
    "frame_storeys": 600,
    "people": 200,
    "pmap": 1000,
    "rooms": 200,
    "far_levels": 200,
    "far_packed": 200,
    "edges": 1700,
    "cave_shell": 1024,
    "planes_tiles": 1700,
    "way_ends": 700,
}
DEFAULT_MB = 1000
MARGIN = 1.15
RESERVE_MB = 3000
GODOT_SLOT_GB = 8
ENV = "BAKE_PIECE_WORKERS"
RECORD_ENV = "BAKE_POOL_PEAKS"
SLOTS = "godot-slots"
COUNT_SHARE = 0.02
KEPT = 3
RUNS = "runs"
_SHARED = {}
_SWAPPED = {}
_POOLS = {}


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


def worker_peak_mb():
    """The most this process held of its own pages, MB: its resident high-water mark less the pages it shares, its parent's above all, and less
    the shared pages the kernel swapped out since the fork (what was out before it, promised() notes, is in no worker's mark). Of these the
    kernel tells only Swap - SwapPss: with n workers up to one part in n + 1 of them still counts as the worker's own, never less. A pool's
    worker asks after every task, however short, and counting the shared pages walks every page it holds: they are counted again only when
    COUNT_SHARE of the time since the last count pays for it, and what the worker copied from its parent since then is missing until it is.
    Never ask as a pool ends: a page the parent wrote since the fork is held by the workers alone, and the last of them alive would count it
    as its own."""
    pid, began = os.getpid(), time.monotonic()
    shared_kb, due = _SHARED.get(pid, (0, began))
    try:
        if began >= due:
            with open("/proc/self/smaps_rollup") as f:
                rows = {line.split()[0]: int(line.split()[1]) for line in f if line.startswith(("Shared_", "Swap"))}
            out_kb = rows.get("Swap:", 0) - rows.get("SwapPss:", 0)
            shared_kb = rows["Shared_Clean:"] + rows["Shared_Dirty:"] + max(0, out_kb - _SWAPPED.get(os.getppid(), out_kb))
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


def godot_slot_mb():
    """GODOT_SLOT_GB of machine.conf in MB: the room the cave shell keeps for a Godot started beside it."""
    try:
        return int(float(paths.machine("GODOT_SLOT_GB", "") or GODOT_SLOT_GB) * 1024)
    except ValueError:
        return GODOT_SLOT_GB * 1024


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


def _record(record):
    try:
        with open(record, encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def _peaks(record):
    """{step: the most a worker of it ever took, MB}: the numbers of the record, all that a checkout from before RUNS reads of it."""
    return {k: int(v) for k, v in _record(record).items() if isinstance(v, (int, float))}


def _runs(data, step):
    """(the kept runs of `step` as [items a worker, peak MB], oldest first; how many full runs in a row its number held at one worker)."""
    runs = data.get(RUNS)
    row = runs.get(step) if isinstance(runs, dict) else None
    return (row["last"], row["held"]) if isinstance(row, dict) else ([], 0)


def _full(last, share):
    return share > 0 and 2 * share >= max([each for each, _peak in last], default=0)


def _measured(data, step, share=None):
    """What a worker of `step` that gets `share` items is measured to take, MB (module doc); 0 when nothing is known."""
    most, (last, _held) = data.get(step, 0), _runs(data, step)
    if share is None or sum(_full(last, each) for each, _peak in last) < KEPT or 2 * share > 3 * max(each for each, _peak in last):
        return most
    return max(peak for _share, peak in last)


def _change(record, change):
    """change(data) on the record under its lock, and the record written again when that returns True."""
    folder = os.path.dirname(record)
    os.makedirs(folder, exist_ok=True)
    with open(record + ".lock", "a", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        data = _record(record)
        if not change(data):
            return
        handle, temporary = tempfile.mkstemp(dir=folder, prefix=".peaks.")
        with os.fdopen(handle, "w", encoding="utf-8") as out:
            json.dump(data, out, indent=0, sort_keys=True)
        os.replace(temporary, record)


def _keep(data, step, last, held):
    if not isinstance(data.get(RUNS), dict):
        data[RUNS] = {}
    data[RUNS][step] = {"last": last, "held": held}


def _charge(step, peak):
    floor = FLOOR_MB.get(step, DEFAULT_MB)
    return max(floor, int(math.ceil(peak * MARGIN))) if peak else floor


def worker_mb(step, share=None):
    """What one worker of `step` that gets `share` items is charged, MB: its floor, or what one was measured to take with MARGIN where that is
    more. Without a share: by the most ever measured."""
    record = record_path()
    return _charge(step, _measured(_record(record), step, share) if record else 0)


def note_peak(step, peak_mb):
    """Keeps a pool's measured worker peak for `step` (the pool's parent, after the pool) by the module's rule, in the named record only. The
    items and workers are those the pool asked workers_for() and promised() with; without them the number can only rise."""
    record, pool = record_path(), _POOLS.get(step, {})
    if not record or peak_mb <= 0:
        return
    peak, count, n = int(peak_mb), pool.get("count"), pool.get("workers")
    tried = pool.pop("trial", None) is not None
    if n:
        print("bake pool %s: %s items on %d workers in %.1f s, a worker's peak %d MB" % (
            step, "?" if count is None else count, n, time.monotonic() - pool["began"], peak), flush=True)
    if n == 1:
        return
    share = count / n if count and n else 0

    def change(data):
        last, held = _runs(data, step)
        rises = data.get(step, 0) < peak
        full = _full(last, share)
        kept = full or (last and peak > max(each for _share, each in last))
        if kept:
            last = [*last, [share, peak]]
            whole = [at for at, (each, _peak) in enumerate(last) if _full(last, each)]
            _keep(data, step, last[whole[-KEPT]:] if len(whole) > KEPT else last, 0 if peak >= data.get(step, 0) else KEPT if tried else held)
        if rises:
            data[step] = peak
        return rises or kept
    _change(record, change)


def _tried(step, count, room, reserve):
    """Whether a pool that its measured number holds at one worker gets two, to measure it again (module doc). `room`: MB free with the
    reserve kept. Counts the full runs held."""
    record, pool = record_path(), _POOLS[step]
    if not record or not count or count < 2 or room < 2 * _charge(step, 0):
        return False
    fits = room + reserve >= 2 * worker_mb(step)
    if pool.get("trial") == count:
        return fits
    tried = []

    def change(data):
        last, held = _runs(data, step)
        if not _full(last, count / 2):
            return False
        if held >= KEPT:
            if not fits:
                return False
            tried.append(True)
        _keep(data, step, last, 0 if tried else held + 1)
        return True
    _change(record, change)
    if tried:
        pool["trial"] = count
    return bool(tried)


def workers_for(step, count=None, want=None, reserve=RESERVE_MB):
    """The processes of `step`'s pool with `count` keys: `want` (else jobs()), capped by the memory rule with `reserve` MB kept free and by
    the keys (at least 1). BAKE_PIECE_WORKERS in the environment is taken as it is (the proofs: N=1, 4, 12)."""
    pool = _POOLS.setdefault(step, {})
    pool["count"] = count
    if os.environ.get(ENV, "").isdigit():
        n = int(os.environ[ENV])
        return max(1, min(n, count if count is not None else n))
    n = want if want else jobs()
    if count is not None:
        n = max(1, min(n, count))
    free = mem_available_mb()
    if free is None:
        return max(1, n)
    room, record = free - reserve - owed_mb(), record_path()
    data = _record(record) if record else {}
    fit = max(1, min(n, room // _charge(step, _measured(data, step, 0))))
    if count is not None and _measured(data, step, count / fit) != _measured(data, step, 0):
        fit = max(1, min(n, room // _charge(step, _measured(data, step))))
    if fit == 1 and n > 1 and _tried(step, count, room, reserve):
        return 2
    return fit


_PROMISES = [0]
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


class promised:
    """`with promised(step, n):` (or end()): the pool's promise of n workers at the step's charge in the ledger while it runs. Made just before
    the fork: it notes what of this process is swapped out then (worker_peak_mb()), and the pool's workers and start (note_peak())."""

    def __init__(self, step, n):
        pool = _POOLS.setdefault(step, {})
        pool.update(workers=n, began=time.monotonic())
        swapped = _swapped_kb()
        if swapped is not None:
            _SWAPPED[os.getpid()] = swapped
        count = pool.get("count")
        self.folder, self.name = slot_dir(), ""
        if n > 1 and self.folder and (os.environ.get("GODOT_SLOT_DIR") or not in_test_run()):
            from bake.shared import slot_charge
            _PROMISES[0] += 1
            self.name = "pool.%d.%d" % (os.getpid(), _PROMISES[0])
            slot_charge.promise(self.folder, self.name, os.getpid(), n * worker_mb(step, count / n if count else None) / 1024.0)

    def end(self):
        if self.name:
            from bake.shared import slot_charge
            slot_charge.withdraw(self.folder, self.name)
            self.name = ""

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.end()
        return False
