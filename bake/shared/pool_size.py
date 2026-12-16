"""How many processes a bake pool may run: the bake's one memory rule (PERF.2). Every pool asks it: the piece runner's pools (imap, as_done,
start, in_order), the planes tiles and the cave shell.

workers_for(step): the processes wanted (BAKE_PIECE_WORKERS in the environment, else BAKE_JOBS of machine.conf, all cores by default),
capped by memory: MemAvailable less the reserve (PLAYER_RESERVE_GB of machine.conf with RESERVE_MB for the system beside it) and less the
growth the running Godots were promised (godot_slot.sh's ledger, <git common dir>/godot-slots or GODOT_SLOT_DIR: each live charge less what
its command holds now, tools/lib/slot_charge.py owed()), over the step's worker charge. The charge is the most a worker of the step was ever measured to take (its private memory, the pages it wrote: the state
inherited by the fork is shared), with MARGIN, kept per step in <git common dir>/bake-pools/peaks.json (BAKE_POOL_PEAKS in the environment
names another record: tools/py_tests.sh gives a test run its own, so a test's small pools never charge a bake); DEFAULT_MB for a step never
measured on this machine. The pool's parent notes each run's peak (note_peak()). The rule moves the count only: a pool's values are the same bytes for
any count (FEAT.107), so it decides none of the bake's output (bake/folders.json `runner`).
"""
from __future__ import annotations

import fcntl
import json
import math
import os
import tempfile

from bake.shared import paths

DEFAULT_MB = 1700
MARGIN = 1.15
RESERVE_MB = 3000
ENV = "BAKE_PIECE_WORKERS"
RECORD_ENV = "BAKE_POOL_PEAKS"
RECORD = os.path.join("bake-pools", "peaks.json")
SLOTS = "godot-slots"

_RECORD = []


def mem_available_mb():
    try:
        with open("/proc/meminfo") as f:
            for line in f:
                if line.startswith("MemAvailable:"):
                    return int(line.split()[1]) // 1024
    except OSError:
        pass
    return None


def private_mb():
    """This process's private memory, MB: what a forked worker wrote."""
    try:
        with open("/proc/self/smaps_rollup") as f:
            kb = sum(int(line.split()[1]) for line in f if line.startswith(("Private_Clean:", "Private_Dirty:")))
        return kb // 1024
    except OSError:
        return 0


def jobs():
    value = os.environ.get(ENV, "")
    if not value.isdigit():
        value = paths.machine("BAKE_JOBS", "")
    return max(1, int(value)) if value.isdigit() else (os.cpu_count() or 1)


def reserve_mb():
    """What a pool leaves free, MB: PLAYER_RESERVE_GB of machine.conf (as godot_slot.sh leaves it for the player) and RESERVE_MB."""
    try:
        player = float(paths.machine("PLAYER_RESERVE_GB", "") or 0)
    except ValueError:
        player = 0.0
    return RESERVE_MB + int(player * 1024)


def slot_dir():
    """godot_slot.sh's ledger folder: GODOT_SLOT_DIR, else <git common dir>/godot-slots; '' outside git."""
    named = os.environ.get("GODOT_SLOT_DIR", "")
    if named:
        return named
    common = paths.common_dir()
    return os.path.join(common, SLOTS) if common else ""


def godots_owed_mb():
    """What the running Godots may still grow, MB (their slot charges less what they hold now)."""
    folder = slot_dir()
    if not folder or not os.path.isdir(folder):
        return 0
    from tools.lib import slot_charge
    return int(slot_charge.owed(slot_charge.live(folder)) * 1024)


def record_path():
    """BAKE_POOL_PEAKS, else <git common dir>/bake-pools/peaks.json, '' outside git (the common dir asked once a process)."""
    named = os.environ.get(RECORD_ENV, "")
    if named:
        return named
    if not _RECORD:
        common = paths.common_dir()
        _RECORD.append(os.path.join(common, RECORD) if common else "")
    return _RECORD[0]


def _peaks(record):
    try:
        with open(record, encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError):
        return {}
    return {k: int(v) for k, v in data.items() if isinstance(v, (int, float))} if isinstance(data, dict) else {}


def worker_mb(step):
    """What one worker of `step` is charged, MB: the most it was ever measured to take, with MARGIN; DEFAULT_MB where never measured. The most
    ever, not the last run's: a test's pool of the same step on a small map must not lower a real bake's charge."""
    record = record_path()
    peak = _peaks(record).get(step) if record else None
    return int(math.ceil(peak * MARGIN)) if peak else DEFAULT_MB


def note_peak(step, peak_mb):
    """Keeps a pool's measured worker peak for `step` where it is the largest yet (the pool's parent, after the pool)."""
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


def workers_for(step, count=None, want=None):
    """The processes of `step`'s pool with `count` keys: `want` (else jobs()), capped by the memory rule and by the keys (at least 1).
    BAKE_PIECE_WORKERS in the environment is taken as it is (the proofs: N=1, 4, 12)."""
    if os.environ.get(ENV, "").isdigit():
        n = int(os.environ[ENV])
        return max(1, min(n, count if count is not None else n))
    n = want if want else jobs()
    free = mem_available_mb()
    if free is not None:
        n = min(n, max(1, (free - reserve_mb() - godots_owed_mb()) // worker_mb(step)))
    if count is not None:
        n = min(n, count)
    return max(1, n)
