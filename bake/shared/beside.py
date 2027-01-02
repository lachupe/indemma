"""One long part of a step's work in a process of its own while the step goes on (rule 3.5). The units of a pass go to bake/shared/piece_runner.py.

Beside starts its processes itself, not through a pool of piece_runner: an executor keeps two threads in the step until its worker is done, and the
step forks its pools meanwhile. A process forked while another thread holds a lock keeps that lock for ever.
"""
from __future__ import annotations

import contextlib
import multiprocessing as mp
import os
import signal
import time
import traceback
import weakref

from bake.shared import code_ran, piece_runner, pool_size
from bake.shared.common import log
from bake.shared.dirty import die_with_parent


def _work(fn, conn, parent, gate):
    piece_runner._enter_worker(None, parent)
    gate.acquire()
    began = time.time()
    try:
        whole, value = True, fn()
    except BaseException:
        whole, value = False, traceback.format_exc()
    code_ran.settle()
    conn.send((whole, value, time.time() - began, pool_size.worker_peak_mb()))
    conn.close()


def _worker(fn, held):
    context = mp.get_context("fork")
    ours, theirs = context.Pipe(duplex=False)
    gate = context.Semaphore(0 if held else 1)
    process = context.Process(target=_work, args=(fn, theirs, os.getpid(), gate), daemon=True)
    process.start()
    theirs.close()
    return process, ours, gate


def _program(popen):
    parent = os.getpid()
    return popen(preexec_fn=lambda: die_with_parent(signal.SIGKILL, parent)), None, None


def _open_here(store):
    names = {os.path.realpath(store) + end for end in ("", "-wal", "-shm")}
    for handle in os.listdir("/proc/self/fd"):
        with contextlib.suppress(OSError):
            if os.readlink("/proc/self/fd/" + handle) in names:
                return True
    return False


def _stop_parts(owner, running):
    while running and os.getpid() == owner:
        running.popitem()[1].part.kill()


class _Running:
    def __init__(self, part, gate, keeps):
        self.part, self.gate, self.keeps, self.began = part, gate, keeps, time.time()

    def let_go(self):
        if self.gate is not None:
            self.gate.release()


class Beside:
    """The parts of a step's work that run beside it, each in one process of its own, until the step takes them.

    begin(name, fn): fn() in a worker forked now, so it sees the state as it is at this call. Its value comes back through a pipe; its reads, code and
    piece kinds through the spools every pool's worker uses. No thread waits for it, so the step may fork its pools meanwhile. A record begun inside
    the step (surface_resume.making(), code_ran.step()) would end without it, so none may run at the fork. `store`: the piece store fn opens. A
    process forked while this one has it open would take SQLite's locks here for its own, so fn then runs here, in order. `keeps`: fn writes only
    what the step's next run reads back, and returns nothing the step needs (keep()). `held`: fn waits, with the state of this call, until
    let_go(name) or until the step waits for it: so it takes no lock the step needs first.
    start(name, popen): the process popen(preexec_fn=...) starts, through step_record's asked() or command(): it writes its own record.
    take(name): waits for the part and gives fn's value; one that failed or was killed fails the step here, by its name, or before that where the
    step sizes a pool (pool_size.returned()). settle(): all that are left. keep(): a step that fails waits for the parts that keep, so its next run
    finds them. stop(): kills all that are left. A part dies with its step. Its memory is promised as a pool worker's is (pool_size.lone) until it
    is done; where the rule sees no room for it beside the step, the step waits for it at once."""

    def __init__(self, say=log):
        self.say, self.running, self.values = say, {}, {}
        self.stop = weakref.finalize(self, _stop_parts, os.getpid(), self.running)

    def begin(self, name, fn, store=None, keeps=False, held=False):
        if store and _open_here(store):
            self.say("  beside the step: %s runs in order, for the piece store is open here" % name)
            self.values[name] = fn()
            return
        if any(not run.release for run in code_ran.receivers()):
            raise RuntimeError("%s cannot run beside the step: a record inside the step's own runs" % name)
        self._begin(name, lambda: _worker(fn, held), keeps)

    def start(self, name, popen):
        self._begin(name, lambda: _program(popen))

    def _begin(self, name, begin, keeps=False):
        if name in self.running or name in self.values:
            raise ValueError("%s runs beside the step already" % name)
        with pool_size.sizing():
            room, part = pool_size.fits(name), pool_size.lone(name)
        try:
            process, conn, gate = begin()
        except BaseException:
            part.end()
            raise
        part.over(process, conn)
        self.running[name] = _Running(part, gate, keeps)
        if not room:
            self.say("  beside the step: no room for %s, so the step waits for it" % name)
            self.values[name] = self._ended(name)

    def _ended(self, name):
        running, asked = self.running[name], time.time()
        running.let_go()
        try:
            value, how = running.part.answer()
        except RuntimeError:
            del self.running[name]
            raise
        del self.running[name]
        self.say("  beside the step: %s, %s, begun %.1fs ago, waited for %.1fs" % (name, how, time.time() - running.began, time.time() - asked))
        return value

    def take(self, name):
        return self.values.pop(name) if name in self.values else self._ended(name)

    def settle(self):
        for name in [*self.values, *self.running]:
            self.take(name)

    def let_go(self, name):
        if name in self.running:
            self.running[name].let_go()

    def keep(self):
        for name in [name for name, running in self.running.items() if running.keeps and not running.part.failed]:
            try:
                self._ended(name)
            except RuntimeError as error:
                self.say("  %s" % error)
