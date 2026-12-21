"""How many processes a bake pool may run: the bake's one memory rule (PERF.2). Every pool asks it: the piece runner's pools (imap, as_done,
start, in_order), the planes tiles and the cave shell.

workers_for(step): the processes wanted (BAKE_PIECE_WORKERS in the environment, else BAKE_JOBS of machine.conf, all cores by default),
capped by memory: MemAvailable less the pool's reserve (RESERVE_MB; the cave shell keeps GODOT_SLOT_GB) and less the growth promised in
godot_slot.sh's ledger (<git common dir>/godot-slots or GODOT_SLOT_DIR, bake/shared/slot_charge.py owed(live())): each running Godot's
charge and each other live pool's promise less what it holds now, over the step's worker charge. The charge is the step's floor (FLOOR_MB:
the charge it had before this rule, else DEFAULT_MB) or, where larger, the most a worker of the step was measured to take, with MARGIN.
Measurements are read and kept only where BAKE_POOL_PEAKS names the record (a release bake, bake/release.sh); a test, a trial or a single
step sizes by the floors. A worker's peak is the high-water mark of its own pages (worker_peak_mb()).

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
from multiprocessing.util import Finalize

from bake.shared import paths

FLOOR_MB = {
    "side_first": 400,
    "side_laid": 400,
    "frame_land": 300,
    "frame_storeys": 600,
    "people": 200,
    "pmap": 1000,
    "rooms": 200,
    "edges": 1700,
    "cave_shell": 1024,
    "planes_tiles": 1700,
}
DEFAULT_MB = 1000
MARGIN = 1.15
RESERVE_MB = 3000
GODOT_SLOT_GB = 8
ENV = "BAKE_PIECE_WORKERS"
RECORD_ENV = "BAKE_POOL_PEAKS"
SLOTS = "godot-slots"
COUNT_SHARE = 0.02
_COUNTS = {}
_PROMISED = [""]


def mem_available_mb():
    try:
        with open("/proc/meminfo") as f:
            for line in f:
                if line.startswith("MemAvailable:"):
                    return int(line.split()[1]) // 1024
    except OSError:
        pass
    return None


class _Count:
    """A process's own pages: its resident high-water mark less the pages it shares, its parent's above all. Counting the shared ones walks every
    page it holds, so the next count waits until COUNT_SHARE of the time since the last one pays for it."""

    def __init__(self):
        self.shared_kb, self.due, self.last = 0, 0.0, None

    def again(self):
        began = time.monotonic()
        with open("/proc/self/smaps_rollup") as f:
            self.shared_kb = sum(int(line.split()[1]) for line in f if line.startswith(("Shared_Clean:", "Shared_Dirty:")))
        self.due = began + (time.monotonic() - began) / COUNT_SHARE

    def peak_mb(self):
        with open("/proc/self/status") as f:
            most = next(int(line.split()[1]) for line in f if line.startswith("VmHWM:"))
        return max(0, most - self.shared_kb) // 1024

    def note_last(self, step):
        self.again()
        note_peak(step, self.peak_mb())


def worker_peak_mb():
    """The most this process held of its own pages, MB. A pool's worker may ask after every task, however short: between two counts the pages it
    copied from its parent are missing, so a worker that got such an answer counts once more as it ends and notes that in the record."""
    count = _COUNTS.setdefault(os.getpid(), _Count())
    try:
        if time.monotonic() >= count.due:
            count.again()
        elif count.last is None and _PROMISED[0] and record_path():
            count.last = Finalize(None, count.note_last, (_PROMISED[0],), exitpriority=0)
        return count.peak_mb()
    except (OSError, ValueError, StopIteration):
        return 0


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


def _peaks(record):
    try:
        with open(record, encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError):
        return {}
    return {k: int(v) for k, v in data.items() if isinstance(v, (int, float))} if isinstance(data, dict) else {}


def worker_mb(step):
    """What one worker of `step` is charged, MB: its floor, or the most it was measured to take with MARGIN where that is more."""
    floor = FLOOR_MB.get(step, DEFAULT_MB)
    record = record_path()
    peak = _peaks(record).get(step) if record else None
    return max(floor, int(math.ceil(peak * MARGIN))) if peak else floor


def note_peak(step, peak_mb):
    """Keeps a pool's measured worker peak for `step` where it is the largest yet (the pool's parent, after the pool), in the named record
    only."""
    record = record_path()
    if not record or peak_mb <= 0:
        return
    folder = os.path.dirname(record)
    os.makedirs(folder, exist_ok=True)
    with open(record + ".lock", "a", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        peaks = _peaks(record)
        if peaks.get(step, 0) >= peak_mb:
            return
        peaks[step] = int(peak_mb)
        handle, temporary = tempfile.mkstemp(dir=folder, prefix=".peaks.")
        with os.fdopen(handle, "w", encoding="utf-8") as out:
            json.dump(peaks, out, indent=0, sort_keys=True)
        os.replace(temporary, record)


def workers_for(step, count=None, want=None, reserve=RESERVE_MB):
    """The processes of `step`'s pool with `count` keys: `want` (else jobs()), capped by the memory rule with `reserve` MB kept free and by
    the keys (at least 1). BAKE_PIECE_WORKERS in the environment is taken as it is (the proofs: N=1, 4, 12)."""
    if os.environ.get(ENV, "").isdigit():
        n = int(os.environ[ENV])
        return max(1, min(n, count if count is not None else n))
    n = want if want else jobs()
    free = mem_available_mb()
    if free is not None:
        n = min(n, max(1, (free - reserve - owed_mb()) // worker_mb(step)))
    if count is not None:
        n = min(n, count)
    return max(1, n)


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
    """`with promised(step, n):` (or end()): the pool's promise of n workers at the step's charge in the ledger while it runs."""

    def __init__(self, step, n):
        self.folder, self.name = slot_dir(), ""
        _PROMISED[0] = step
        if n > 1 and self.folder and (os.environ.get("GODOT_SLOT_DIR") or not in_test_run()):
            from bake.shared import slot_charge
            _PROMISES[0] += 1
            self.name = "pool.%d.%d" % (os.getpid(), _PROMISES[0])
            slot_charge.promise(self.folder, self.name, os.getpid(), n * worker_mb(step) / 1024.0)

    def end(self):
        _PROMISED[0] = ""
        if self.name:
            from bake.shared import slot_charge
            slot_charge.withdraw(self.folder, self.name)
            self.name = ""

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.end()
        return False
