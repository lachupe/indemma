"""The bake's one fork pool for the per-piece work inside a step: fn(key) over the keys on N forked workers, the values back in key order.

Workers inherit the step's state by the fork (nothing pickled in); only fn's values come back and the parent alone writes the store. fn is
a pure function of its key and the state at the fork. A worker that dies (killed for memory) fails the run with BrokenProcessPool.
N: BAKE_PIECE_WORKERS, else machine.conf's BAKE_JOBS, capped by memory (STEP_MB a worker) and the keys; one worker, fewer than MIN_KEYS
keys or a call inside a worker run in this process.
"""
from __future__ import annotations

import multiprocessing as mp
from concurrent.futures import ProcessPoolExecutor
from multiprocessing.reduction import ForkingPickler
import os
import time

from bake.shared import code_ran, reads, worker_report

STEP_MB = {
    "side_first": 400,
    "side_laid": 400,
    "frame_land": 300,
    "frame_storeys": 600,
    "people": 200,
    "pmap": 1000,
    "rooms": 200,
}
DEFAULT_MB = 1000
RESERVE_MB = 3000
MIN_KEYS = 8
ENV = "BAKE_PIECE_WORKERS"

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
    """The cores a step's pieces may take: BAKE_PIECE_WORKERS, else BAKE_JOBS of machine.conf (bake/shared/ctx.py machine_jobs(): all cores)."""
    value = os.environ.get(ENV, "")
    if value.isdigit():
        return max(1, int(value))
    from bake.shared import ctx
    return ctx.machine_jobs()


def workers_for(step, count=None):
    """N for `step` with `count` keys: jobs(), capped by the memory budget and by the keys (at least 1)."""
    n = jobs()
    if os.environ.get(ENV, "").isdigit():
        return max(1, min(n, count if count is not None else n))
    free = _mem_available_mb()
    if free is not None:
        n = min(n, max(1, (free - RESERVE_MB) // STEP_MB.get(step, DEFAULT_MB)))
    if count is not None:
        n = min(n, count)
    return max(1, n)


def _private_mb():
    try:
        with open("/proc/self/smaps_rollup") as f:
            kb = sum(int(line.split()[1]) for line in f if line.startswith(("Private_Clean:", "Private_Dirty:")))
        return kb // 1024
    except OSError:
        return 0


_JOB = None
_IN_WORKER = False
_RECEIPT = None


def _enter_worker(job):
    global _JOB, _IN_WORKER, _RECEIPT
    _JOB, _IN_WORKER = job, True
    _RECEIPT = worker_report.inherit()


def _run_chunk(index):
    fn, chunks = _JOB
    out = bytes(ForkingPickler.dumps([fn(k) for k in chunks[index]]))
    mb = _private_mb()
    sources, inputs = code_ran.settle(), reads.worker_receipt()
    return out, mb, (_RECEIPT, index, sources, inputs)


def _executor(workers, job):
    return ProcessPoolExecutor(max_workers=workers, mp_context=mp.get_context("fork"), initializer=_enter_worker, initargs=(job,))


class _WorkerReports:
    def __init__(self):
        self.token = os.urandom(16)
        self.runs = code_ran.receivers()
        self.inputs = reads.active_recordings()
        self.pending = set()
        for run in self.runs:
            if run.runtime is not None:
                run.pending.add(self.token)

    def submit(self, pool, index):
        self.pending.add(index)
        with worker_report.forking(self.token):
            return pool.submit(_run_chunk, index)

    def collect(self, index, future):
        values, mb, *reports = future.result()
        expected = (self.token, index, tuple(run.spool for run in self.runs), tuple(rec.spool for rec in self.inputs))
        if reports == [expected]:
            self.pending.remove(index)
        return ForkingPickler.loads(values), mb

    def finish(self):
        if self.pending:
            for rec in self.inputs:
                rec.report_failed = True
        for run in self.runs:
            if self.pending:
                run.reject("incomplete worker report")
            run.pending.discard(self.token)


def chunks_of(items, n):
    """Contiguous parts of `items`, about four a worker (a slow part does not hold the others), in order; one item a part when there are few."""
    size = 1 if len(items) <= n * 4 else len(items) // (n * 4) + 1
    return [items[k:k + size] for k in range(0, len(items), size)]


def in_worker():
    """True in a pool's worker: it runs nested work in its own process."""
    return _IN_WORKER


def imap(fn, items, workers, step="pmap", chunk=None, isolate=False, min_items=MIN_KEYS):
    """fn(item) for every item, yielded in order as they are done, on `workers` processes forked from this one (fn and the items inherited:
    only the parts' indices are sent, only fn's values come back): the bake's one fork pool for per-piece work. The caller consumes the
    values in order (and alone writes what it keeps). Sequential in this process for one worker, fewer than MIN_KEYS items or inside a
    pool's worker. `chunk`: items a part (default: about four parts a worker). `isolate`: fn leaves state behind in its process (the surface's
    tile jobs): always in a forked worker, one at least, never in this process (unless this is a pool's worker already)."""
    items = list(items)
    t0 = time.time()
    if in_worker() or (not isolate and (workers <= 1 or len(items) < min_items)):
        for item in items:
            yield fn(item)
        RUNS.append((step, len(items), 1, time.time() - t0, 0))
        return
    chunks = [items[k:k + chunk] for k in range(0, len(items), chunk)] if chunk else chunks_of(items, workers)
    peak = 0
    pool = _executor(max(1, min(workers, len(chunks))), (fn, chunks))
    reports = _WorkerReports()
    try:
        futures = [reports.submit(pool, index) for index in range(len(chunks))]
        for index, future in enumerate(futures):
            part, mb = reports.collect(index, future)
            futures[index] = None
            peak = max(peak, mb)
            yield from part
    finally:
        pool.shutdown(wait=True, cancel_futures=True)
        reports.finish()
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
        self.step, self.keys, self.t0 = step, list(keys), time.time()
        self.values, self.pool, self.futures, self.workers = None, None, None, workers
        if not self.keys or in_worker() or (not isolate and (workers <= 1 or len(self.keys) < MIN_KEYS)):
            self.values = [fn(k) for k in self.keys]
            self.workers = 1
            return
        chunks = chunks_of(self.keys, workers)
        self.pool = _executor(max(1, min(workers, len(chunks))), (fn, chunks))
        self.reports = _WorkerReports()
        try:
            self.futures = [self.reports.submit(self.pool, index) for index in range(len(chunks))]
        except BaseException:
            self.pool.shutdown(wait=True, cancel_futures=True)
            self.reports.finish()
            raise

    def take(self):
        """{key: fn(key)} in the keys' order."""
        peak = 0
        if self.values is None:
            try:
                parts = [self.reports.collect(index, future) for index, future in enumerate(self.futures)]
            finally:
                self.pool.shutdown(wait=True, cancel_futures=True)
                self.reports.finish()
                self.futures = None
            self.values = [v for part, _ in parts for v in part]
            peak = max((mb for _, mb in parts), default=0)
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
