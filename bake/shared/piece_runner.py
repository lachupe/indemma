"""The bake's one fork pool for the per-piece work inside a step: fn(key) over the keys on N forked workers, the values back in key order.

Workers inherit the step's state by the fork (nothing pickled in); only fn's values come back and the parent alone writes the store. fn is
a pure function of its key and the state at the fork. A worker that dies (killed for memory) fails the run with BrokenProcessPool.
N: the bake's one memory rule (bake/shared/pool_size.py workers_for()), for a count the caller asks too; one worker, fewer than MIN_KEYS
keys or a call inside a worker run in this process. Each pool notes its workers' peak for the rule (pool_size.note_peak()).

in_order() is the same pool for a pass whose objects change a shared grid one after another (the word cliffs, the cave mouths): each
object names the box of every grid it reads and writes, and starts once each earlier object whose box meets its own is committed.
"""
from __future__ import annotations

import heapq
import multiprocessing as mp
from concurrent.futures import FIRST_COMPLETED, ProcessPoolExecutor, as_completed, wait
import os
import time
import weakref

import numpy as np

from bake.shared import code_ran
from bake.shared.pool_size import note_peak, promised, sizing, worker_peak_mb, workers_for
from bake.shared.dirty import as_worker

MIN_KEYS = 8

RUNS = []


_JOB = None
_IN_WORKER = False


def _enter_worker(job, parent):
    global _JOB, _IN_WORKER
    as_worker(parent)
    _JOB, _IN_WORKER = job, True


def _run_chunk(index):
    fn, chunks = _JOB
    out = [fn(k) for k in chunks[index]]
    code_ran.settle()
    return out, worker_peak_mb()


def _executor(workers, job):
    return ProcessPoolExecutor(max_workers=workers, mp_context=mp.get_context("fork"), initializer=_enter_worker,
                               initargs=(job, os.getpid()))


def pool(workers):
    """A fork pool for a step's own scheduling (a ProcessPoolExecutor): its workers run as_worker(), so a stop ends them and they die with
    the step, never holding its bake lock."""
    return ProcessPoolExecutor(max_workers=workers, mp_context=mp.get_context("fork"), initializer=as_worker, initargs=(os.getpid(),))


def _run_task(at):
    fn, _ = _JOB
    out = fn(*at)
    code_ran.settle()
    return out, worker_peak_mb()


class Tasks:
    """One fork pool for fn(*args) calls given one at a time while the parent goes on: fn sees the state as it is at the first give().
    `count`: how many keys the calls are about, which sizes the pool."""

    def __init__(self, step, fn, count):
        self.step, self.count, self.workers, self.t0, self.peak = step, count, workers_for(step, count), time.time(), 0
        self.promise = promised(step, self.workers)
        self.pool = _executor(self.workers, (fn, None))

    def give(self, *args):
        return self.pool.submit(_run_task, args)

    def value(self, future):
        out, mb = future.result()
        self.peak = max(self.peak, mb)
        return out

    def close(self):
        """Ends the workers; a call that is not done is given up."""
        manager = self.pool._executor_manager_thread
        self.pool.kill_workers()
        if manager is not None:
            manager.join()
        self.promise.end()
        note_peak(self.step, self.peak)
        RUNS.append((self.step, self.count, self.workers, time.time() - self.t0, self.peak))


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
    peak = 0
    with sizing():
        workers = min(workers, workers_for(step, len(items), want=workers))
        chunks = [items[k:k + chunk] for k in range(0, len(items), chunk)] if chunk else chunks_of(items, workers)
        size = max(1, min(workers, len(chunks)))
        promise = promised(step, size)
    pool = _executor(size, (fn, chunks))
    try:
        futures = [pool.submit(_run_chunk, index) for index in range(len(chunks))]
        for future in futures:
            part, mb = future.result()
            peak = max(peak, mb)
            yield from part
    finally:
        pool.shutdown(wait=True, cancel_futures=True)
        promise.end()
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


def as_done(fn, items, workers, take, step="pmap", isolate=False, min_items=MIN_KEYS):
    """take(item, fn(item)) for every item, each the moment its worker finishes it (in no set order): for a step that puts each result in
    the store as it comes, so a stopped run keeps every one finished (bake/shared/dirty.py checkpoint()). When the run ends early (a stop's
    KeyboardInterrupt, an error in fn or take), the workers are killed and every result they had already finished is taken before the
    error goes on. One item a part; the rest as imap()."""
    items = list(items)
    t0 = time.time()
    if not items:
        return
    if in_worker() or (not isolate and (workers <= 1 or len(items) < min_items)):
        for item in items:
            take(item, fn(item))
        RUNS.append((step, len(items), 1, time.time() - t0, 0))
        return
    peak = 0
    with sizing():
        workers = min(workers, workers_for(step, len(items), want=workers))
        size = max(1, min(workers, len(items)))
        promise = promised(step, size)
    pool = _executor(size, (fn, [[item] for item in items]))
    futures, taken, current = {}, set(), None
    try:
        futures = {pool.submit(_run_chunk, index): index for index in range(len(items))}
        for future in as_completed(futures):
            part, mb = future.result()
            peak = max(peak, mb)
            current = future
            take(items[futures[future]], part[0])
            taken.add(future)
            current = None
    except BaseException as error:
        manager = pool._executor_manager_thread
        pool.kill_workers()
        if manager is not None:
            manager.join()
        if current is not None and not isinstance(error, KeyboardInterrupt):
            taken.add(current)
        for future, index in futures.items():
            if future not in taken and future.done() and not future.cancelled() and future.exception() is None:
                taken.add(future)
                take(items[index], future.result()[0][0])
        raise
    finally:
        pool.shutdown(wait=True, cancel_futures=True)
        promise.end()
    note_peak(step, peak)
    RUNS.append((step, len(items), workers, time.time() - t0, peak))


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


def _closed(pool, promise):
    try:
        pool.shutdown(wait=True, cancel_futures=True)
    finally:
        promise.end()


class Pending:
    """start()'s run: the values of fn over the keys as of the moment start() was called, taken with take()."""

    def __init__(self, step, keys, fn, workers, isolate):
        self.step, self.keys, self.t0 = step, list(keys), time.time()
        self.values, self.pool, self.futures, self.workers = None, None, None, workers
        if not self.keys or in_worker() or (not isolate and (workers <= 1 or len(self.keys) < MIN_KEYS)):
            self.values = [fn(k) for k in self.keys]
            self.workers = 1
            return
        with sizing():
            self.workers = workers = min(workers, workers_for(step, len(self.keys), want=workers))
            chunks = chunks_of(self.keys, workers)
            size = max(1, min(workers, len(chunks)))
            promise = promised(step, size)
        try:
            self.pool = _executor(size, (fn, chunks))
            self.futures = [self.pool.submit(_run_chunk, index) for index in range(len(chunks))]
        except BaseException:
            if self.pool is not None:
                self.pool.shutdown(wait=True, cancel_futures=True)
            promise.end()
            raise
        self.closed = weakref.finalize(self, _closed, self.pool, promise)

    def take(self):
        """{key: fn(key)} in the keys' order."""
        peak = 0
        if self.values is None:
            try:
                parts = [future.result() for future in self.futures]
            finally:
                self.closed()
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


def clipped(boxes, grids):
    """{grid: (j0, j1, i0, i1)} with each box inside its grid, the empty ones left out."""
    out = {}
    for name, (j0, j1, i0, i1) in boxes.items():
        rows, columns = grids[name].shape[:2]
        j0, j1, i0, i1 = max(int(j0), 0), min(int(j1), rows), max(int(i0), 0), min(int(i1), columns)
        if j1 > j0 and i1 > i0:
            out[name] = (j0, j1, i0, i1)
    return out


BUCKET = 64


def waits_for(boxes):
    """For each object's boxes ({grid: (j0, j1, i0, i1)}), the latest earlier object whose box on some grid meets its own (-1: none): the
    one it waits for, all those before it being committed first. Boxes are found through buckets of BUCKET points a side."""
    buckets = {}
    out = []
    for k, own in enumerate(boxes):
        last = -1
        for name, (j0, j1, i0, i1) in own.items():
            for bj in range(j0 // BUCKET, (j1 - 1) // BUCKET + 1):
                for bi in range(i0 // BUCKET, (i1 - 1) // BUCKET + 1):
                    held = buckets.setdefault((name, bj, bi), [])
                    for j in reversed(held):
                        if j <= last:
                            break
                        b0, b1, c0, c1 = boxes[j][name]
                        if b0 < j1 and b1 > j0 and c0 < i1 and c1 > i0:
                            last = j
                            break
                    held.append(k)
        out.append(last)
    return out


def _poison(grid):
    if grid.dtype == bool:
        return True
    if np.issubdtype(grid.dtype, np.floating):
        return np.nan
    return np.iinfo(grid.dtype).max


def _enter_in_order(job, parent):
    global _JOB, _IN_WORKER
    as_worker(parent)
    _JOB, _IN_WORKER = job, True
    items, compute, grids, check = job
    if check:
        for grid in grids.values():
            grid[...] = _poison(grid)


def _in_order_task(batch):
    items, compute, grids, check = _JOB
    values = []
    for k, patch in batch:
        for name, ((j0, j1, i0, i1), data) in patch.items():
            grids[name][j0:j1, i0:i1] = data
        try:
            values.append(compute(items[k]))
        finally:
            if check:
                for name, ((j0, j1, i0, i1), _data) in patch.items():
                    grids[name][j0:j1, i0:i1] = _poison(grids[name])
    code_ran.settle()
    return values, worker_peak_mb()


CHECK_ENV = "BAKE_PIECE_CHECK"
BATCH = 64


def in_order(step, items, region, compute, commit, grids, workers=None, check=None):
    """commit(item, compute(item)) for every item in order, the computes on `workers` forked workers: the serial pass's bytes. `grids`
    {name: array}: what the pass changes (commit() alone writes them, in the parent); region(item) {name: (j0, j1, i0, i1)}: the box of each
    grid that compute(item) reads (and commit(item) writes). Everything else compute reads must stay as it was at the call. An item is sent
    with its boxes as they stand once every earlier item whose box meets one of its own is committed, so it sees what the serial pass
    shows it. Items ready at once meet no box of each other's, so they go to a worker in batches. `check`: each worker's grids hold a poison (NaN, True, the int's top) wherever the item it runs was not sent, so a read
    past a box shows in the result (tests/test_piece_runner.py InOrder); None: BAKE_PIECE_CHECK=1."""
    items = list(items)
    check = os.environ.get(CHECK_ENV) == "1" if check is None else check
    t0 = time.time()
    n = workers if workers is not None else workers_for(step, len(items))
    if in_worker() or n <= 1 or len(items) < MIN_KEYS:
        for item in items:
            commit(item, compute(item))
        RUNS.append((step, len(items), 1, time.time() - t0, 0))
        return
    boxes = [clipped(region(item), grids) for item in items]
    ready = {}
    for k, j in enumerate(waits_for(boxes)):
        ready.setdefault(j + 1, []).append(k)
    queue = list(ready.get(0, ()))
    heapq.heapify(queue)
    running, done, committed, peak = {}, {}, 0, 0
    with sizing():
        n = min(n, workers_for(step, len(items), want=n))
        promise = promised(step, n)
    pool = ProcessPoolExecutor(max_workers=n, mp_context=mp.get_context("fork"), initializer=_enter_in_order,
                               initargs=((items, compute, grids, check), os.getpid()))
    try:
        while committed < len(items):
            while queue and len(running) < 2 * n:
                size = max(1, min(BATCH, len(queue) // (2 * n)))
                batch = [heapq.heappop(queue) for _ in range(min(size, len(queue)))]
                sent = [(k, {name: (b, grids[name][b[0]:b[1], b[2]:b[3]].copy()) for name, b in boxes[k].items()}) for k in batch]
                running[pool.submit(_in_order_task, sent)] = batch
            if committed in done:
                commit(items[committed], done.pop(committed))
                committed += 1
                for k in ready.get(committed, ()):
                    heapq.heappush(queue, k)
                continue
            finished, _ = wait(running, return_when=FIRST_COMPLETED)
            for future in finished:
                values, mb = future.result()
                peak = max(peak, mb)
                done.update(zip(running.pop(future), values))
    finally:
        pool.shutdown(wait=True, cancel_futures=True)
        promise.end()
    note_peak(step, peak)
    RUNS.append((step, len(items), n, time.time() - t0, peak))


def report(step=None, since=0):
    lines = []
    for name, count, n, seconds, peak in RUNS[since:]:
        if step is None or name == step:
            lines.append("piece runner: %s %d keys on %d workers in %.1f s (worker peak %d MB)" % (name, count, n, seconds, peak))
    return lines
