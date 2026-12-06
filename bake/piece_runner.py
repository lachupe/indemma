"""One parallel runner for the per-piece work inside a step (FEAT.517 bake reshaping, round 2, worker P).

The user (2026-12-05): "I was actually mainly talking about processing one step in parallel, i.e. run 12 transformers of the same stage at
once, not one."

    from bake import piece_runner
    fresh = piece_runner.compute("side_first", dirty_keys, lambda k: one(k))     # {key: value}, in the order of the keys given
    for k in sorted(fresh):
        d.put(KIND, k, fresh[k])                                                   # the parent alone writes (bake/dirty.py)

compute() runs fn(key) for every key in a fork pool of N workers. Each worker inherits the step's whole read-only state copy-on-write (the
fine grid, the side context, the step's closures: nothing of it is pickled); only the keys' indices go to a worker and only fn's return
values (the output bytes, small) come back. The parent is the only process that writes to SQLite: a step puts what compute() returned in
key order, so the store, the change log (the journal) and the WrongOwner / SecondWrite guards are those of the sequential run. A worker
must not touch the store (its connection is the parent's: never used across a fork).

fn must be a pure function of its key and the state at the fork: a key's value may not depend on which other keys the same process
computed before it (a cache filled by an earlier key is fine when it holds the same values). Process-wide side state a key registers
(model sizes read, prop depths) goes back with its value and is merged by the parent in key order, never left in the worker.

N (workers_for()): BAKE_PIECE_WORKERS in the environment (the proofs: N=1, 4, 12), else BAKE_JOBS of machine.conf (all cores by default),
capped by memory: (MemAvailable - PLAYER_RESERVE_GB) / the step's worker charge. The charge is the step's own measured worker peak (a
worker's private memory, the pages it wrote, since the inherited state is shared), the most ever, kept per step in <git common dir>/
bake-pools/peaks.json, with MARGIN, as godot_slot.sh charges a Godot its measured peak; DEFAULT_MB for a step never measured on this
machine (PERF.2). Every pool of the bake is sized here: imap(), start() and the callers that fork their own
processes (the planes tiles, the cave shell) ask workers_for(). N=1, a daemon process (a pool's worker cannot fork a pool of its own) or
fewer keys than MIN_KEYS run in the parent, one key after another: the same values.
"""
from __future__ import annotations

import fcntl
import json
import math
import multiprocessing as mp
import os
import tempfile
import time

DEFAULT_MB = 1200
MARGIN = 1.15
MIN_KEYS = 8
ENV = "BAKE_PIECE_WORKERS"
RECORD = os.path.join("bake-pools", "peaks.json")

RUNS = []


def _mem_available_mb():
    try:
        with open("/proc/meminfo") as f:
            for line in f:
                if line.startswith("MemAvailable:"):
                    return int(line.split()[1]) // 1024
    except OSError:
        pass
    return None


def jobs():
    """The cores a step's pieces may take: BAKE_PIECE_WORKERS, else BAKE_JOBS of machine.conf (bake/ctx.py machine_jobs(): all cores)."""
    value = os.environ.get(ENV, "")
    if value.isdigit():
        return max(1, int(value))
    from bake import ctx
    return ctx.machine_jobs()


_RECORD = []


def record_path():
    """<git common dir>/bake-pools/peaks.json, '' outside git (asked once a process)."""
    if not _RECORD:
        from bake import paths
        common = paths.common_dir()
        _RECORD.append(os.path.join(common, RECORD) if common else "")
    return _RECORD[0]


def reserve_mb():
    """PLAYER_RESERVE_GB of machine.conf in MB: the memory a pool leaves free, as godot_slot.sh leaves it for the player."""
    from bake import paths
    value = paths.machine("PLAYER_RESERVE_GB", "") or "8"
    try:
        return int(float(value) * 1024)
    except ValueError:
        return 8 * 1024


def _peaks(record):
    try:
        with open(record, encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError):
        return {}
    return {k: int(v) for k, v in data.items() if isinstance(v, (int, float))} if isinstance(data, dict) else {}


def worker_mb(step):
    """What one worker of `step` is charged, MB: the most it was ever measured to take, with MARGIN; DEFAULT_MB where never measured. The
    most ever, not the last runs': a test's pool of the same step on a small map must not lower a real bake's charge."""
    record = record_path()
    peak = _peaks(record).get(step) if record else None
    return int(math.ceil(peak * MARGIN)) if peak else DEFAULT_MB


def note_peak(step, peak_mb):
    """Keeps a pool's measured worker peak for `step` where it is the largest yet (the parent, after the pool)."""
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
    """N for `step` with `count` keys: `want` (else jobs()), capped by the memory budget and by the keys (at least 1)."""
    n = want if want else jobs()
    if os.environ.get(ENV, "").isdigit():
        n = int(os.environ[ENV])
        return max(1, min(n, count if count is not None else n))
    free = _mem_available_mb()
    if free is not None:
        n = min(n, max(1, (free - reserve_mb()) // worker_mb(step)))
    if count is not None:
        n = min(n, count)
    return max(1, n)


def private_mb():
    try:
        with open("/proc/self/smaps_rollup") as f:
            kb = sum(int(line.split()[1]) for line in f if line.startswith(("Private_Clean:", "Private_Dirty:")))
        return kb // 1024
    except OSError:
        return 0


_JOB = None


def _run_chunk(index):
    fn, chunks = _JOB
    return [fn(k) for k in chunks[index]], private_mb()


def chunks_of(items, n):
    """Contiguous parts of `items`, about four a worker (a slow part does not hold the others), in order; one item a part when there are few."""
    size = 1 if len(items) <= n * 4 else len(items) // (n * 4) + 1
    return [items[k:k + size] for k in range(0, len(items), size)]


def in_worker():
    """True in a pool's worker (a daemon process): it cannot fork a pool of its own."""
    return mp.current_process().daemon


def imap(fn, items, workers, step="pmap", chunk=None, isolate=False, min_items=MIN_KEYS):
    """fn(item) for every item, yielded in order as they are done, on `workers` processes forked from this one (fn and the items inherited:
    only the parts' indices are sent, only fn's values come back): the bake's one fork pool for per-piece work. The caller consumes the
    values in order (and alone writes what it keeps). Sequential in this process for one worker, fewer than MIN_KEYS items or inside a
    pool's worker. `chunk`: items a part (default: about four parts a worker). `isolate`: fn leaves state behind in its process (the surface's
    tile jobs): always in a forked worker, one at least, never in this process (unless this is a pool's worker already)."""
    global _JOB
    items = list(items)
    t0 = time.time()
    if in_worker() or (not isolate and (workers <= 1 or len(items) < min_items)):
        for item in items:
            yield fn(item)
        RUNS.append((step, len(items), 1, time.time() - t0, 0))
        return
    workers = min(workers, workers_for(step, len(items), want=workers)) if workers > 1 else 1
    chunks = [items[k:k + chunk] for k in range(0, len(items), chunk)] if chunk else chunks_of(items, workers)
    saved, _JOB = _JOB, (fn, chunks)
    peak = 0
    try:
        with mp.get_context("fork").Pool(max(1, min(workers, len(chunks)))) as pool:
            for part, mb in pool.imap(_run_chunk, range(len(chunks))):
                peak = max(peak, mb)
                yield from part
    finally:
        _JOB = saved
    note_peak(step, peak)
    RUNS.append((step, len(items), workers, time.time() - t0, peak))


class pooled:
    """`with pooled(workers, step) as pool: for v in pool.imap(fn, items, chunksize=k)`: imap() in the shape of a multiprocessing pool's."""

    def __init__(self, workers, step="pmap", isolate=False):
        self.workers, self.step, self.isolate = workers, step, isolate

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def imap(self, fn, items, chunksize=None):
        return imap(fn, items, self.workers, self.step, chunk=chunksize, isolate=self.isolate)


def map_ordered(fn, items, workers, step="pmap", min_items=MIN_KEYS):
    """[fn(item) for item in items] in order: imap() whole."""
    return list(imap(fn, items, workers, step, min_items=min_items))


def parts(step, calls, fn):
    """fn(part) for contiguous parts of the sorted `calls`, one a worker: for a step whose compute takes a set of calls at once and has a
    cost per run (the people's whole-map tables): [(part, fn(part))] in order."""
    order = sorted(calls)
    n = workers_for(step, len(order))
    size = -(-len(order) // n) if order else 1
    split = [order[k:k + size] for k in range(0, len(order), size)]
    return list(zip(split, map_ordered(fn, split, n, step, min_items=2)))


class Pending:
    """start()'s run: the values of fn over the keys as of the moment start() was called, taken with take()."""

    def __init__(self, step, keys, fn, workers, isolate):
        global _JOB
        self.step, self.keys, self.t0 = step, list(keys), time.time()
        self.values, self.pool, self.async_, self.workers = None, None, None, workers
        if not self.keys or in_worker() or (not isolate and (workers <= 1 or len(self.keys) < MIN_KEYS)):
            self.values = [fn(k) for k in self.keys]
            self.workers = 1
            return
        workers = min(workers, workers_for(step, len(self.keys), want=workers)) if workers > 1 else 1
        self.workers = workers
        chunks = chunks_of(self.keys, workers)
        saved, _JOB = _JOB, (fn, chunks)
        try:
            self.pool = mp.get_context("fork").Pool(max(1, min(workers, len(chunks))))
        finally:
            _JOB = saved
        self.async_ = self.pool.map_async(_run_chunk, range(len(chunks)), chunksize=1)

    def take(self):
        """{key: fn(key)} in the keys' order."""
        peak = 0
        if self.values is None:
            try:
                parts = self.async_.get()
            finally:
                self.pool.close()
                self.pool.join()
            self.values = [v for part, _ in parts for v in part]
            peak = max((mb for _, mb in parts), default=0)
            note_peak(self.step, peak)
        RUNS.append((self.step, len(self.keys), self.workers, time.time() - self.t0, peak))
        return dict(zip(self.keys, self.values))


def start(step, keys, fn, workers=None, isolate=False):
    """compute() begun now and taken later (Pending.take()): the workers fork at once, so fn sees the state as it is at this call while the
    parent goes on. `isolate`: fn leaves state behind in its process, so it always runs in a forked worker (unless this is a pool's worker)."""
    keys = list(keys)
    n = workers if workers is not None else workers_for(step, len(keys))
    return Pending(step, keys, fn, n, isolate)


def compute(step, keys, fn, workers=None, isolate=False):
    """{key: fn(key)} for every key of `keys` (in their order), fn run in workers_for(step) forked workers. The caller (the parent) puts the
    values in the store in key order."""
    return start(step, keys, fn, workers, isolate).take()


def report(step=None):
    """`piece runner: STEP K keys on N workers in S s (worker peak M MB)` for this process's runs (of `step`, else all)."""
    lines = []
    for name, count, n, seconds, peak in RUNS:
        if step is None or name == step:
            lines.append("piece runner: %s %d keys on %d workers in %.1f s (worker peak %d MB)" % (name, count, n, seconds, peak))
    return lines
