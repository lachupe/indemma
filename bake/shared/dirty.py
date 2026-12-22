"""The dirty set a bake step works from (FEAT.517 bake reshaping, worker D's shared contract; bake/shared/store.py is the store).

The user (2026-12-05): "Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will
show what changes." / "may 2 transformers mutate the same rooms in different way one after another? This needs to be guarded".

    d = Dirty("side_first", ["edge", "side_row"])
    if d.skip:                                                         # no input kind changed and the code key is equal: do not run
        return
    keys = d.keys("edge")                                              # ALL, or the keys changed since the step's cursor
    ...compute outside the lock (Godot, pools)...
    d.put("tile", "0/3/4", data)                                       # bytes, or any value canon() takes; buffered
    d.remove("tile", "0/9/9")
    d.done()                                                           # puts, removals and the cursor in ONE transaction

keys(kind) is ALL when the store is new for this step or the code its last run recorded changed (bake/shared/code_ran.py: the files the
step ran, not its import graph; every piece names the step's one code set, so every piece is dirty), else the sorted keys of the kind whose seq is past the step's cursor, removals included (get_bytes(kind, key) is None for a removed one).
`ALL` is a sentinel, not a list: write `d.keys_or_all(kind)` to get the list of every live key when it is ALL. The cursor is the store's
seq when the Dirty was made (what the step read), not the seq of done(): a change another step commits during the compute stays dirty
for the next run. A put or removal of a kind another step owns raises WrongOwner at once (the guard of bake/shared/store.py); two writes of one
(kind, key) with different bytes raise SecondWrite at done(). Nothing is written before done(), checkpoint() or the close() of a run that
checkpointed; a step that fails leaves the cursor. done() says the step's one line (line()) unless the owner of the Dirty says it with its own counts (`own_line`).
Inputs are only read: a step lists the kinds it reads in `input_kinds` and writes its own kinds.

The user (2026-12-13): "every step is RESUMABLE", "Partial results have to be extended, not thrown out". checkpoint() commits the puts
and removals so far with the code the run has run so far (the store's `held` row; the keys in `held_key`), never the cursor. The next
Dirty of the step takes them up when that code is unchanged and no input kind moved since the stopped run read the store: it starts
from the stopped run's cursor and code state (ALL stays ALL), and resumed(kind) are the keys the stopped run finished, which the step
does not compute again. Otherwise the step's pieces are a mix of two runs, so the run is ALL and the held keys are dropped at its first
commit. done() ends the hold. Commits are batched by time (HOLD_S); close() of a stopped run commits the rest, so only a hard kill loses
the last few seconds of results. A stop is SIGINT or SIGTERM (stop_on()); the runner (bake/step_folders.py) hands its own stop to the step
as SIGTERM.
"""
from __future__ import annotations

import ctypes
import gc
import os
import signal
import threading
import time
import weakref

from bake.shared import code_ran
from bake.shared import store as store_mod
from bake.shared.store import Store, Tx, WrongOwner, canon, digest, store_path


class _All:
    def __repr__(self):
        return "ALL"

    def __iter__(self):
        raise TypeError("ALL is not a list of keys: use Dirty.keys_or_all(kind)")

    def __bool__(self):
        return True


ALL = _All()
HOLD_S = 5.0


def _stop(signum, frame):
    raise KeyboardInterrupt("signal %d" % signum)


def stop_on(signals=(signal.SIGINT, signal.SIGTERM)):
    """Each of `signals` raises KeyboardInterrupt in this process, whatever disposition it inherited (bash starts a detached job's commands
    with SIGINT ignored), so a stopped step runs its close() and flushes what it finished. A handler the process set itself stays."""
    if threading.current_thread() is not threading.main_thread():
        return
    for signum in signals:
        if signal.getsignal(signum) in (signal.SIG_DFL, signal.SIG_IGN, signal.default_int_handler):
            signal.signal(signum, _stop)


PR_SET_PDEATHSIG = 1
_PRCTL = ctypes.CDLL(None, use_errno=True).prctl


def die_with_parent(signum, parent):
    """This process gets `signum` the moment its parent `parent` (a pid) ends, however it ends (Linux prctl PR_SET_PDEATHSIG), and ends at
    once when that parent is gone already: a bake step and its pool's workers never outlive the process that started them. Called in a
    forked child before anything else, so it imports and looks up nothing (a fork of a threaded process may hold the import lock)."""
    if _PRCTL(PR_SET_PDEATHSIG, signum, 0, 0, 0) != 0:
        raise OSError(ctypes.get_errno(), "prctl(PR_SET_PDEATHSIG) failed")
    if os.getppid() != parent:
        os._exit(1)


def as_worker(parent):
    """A pool's forked worker (bake/shared/piece_runner.py): it holds nothing to commit, so a stop (SIGINT, SIGTERM) ends it at once
    whatever handler it inherited from its step (stop_on()), and it dies with its step `parent`. Its collections pass over what it inherited:
    a collection writes into every object it looks at, and so copies the parent's whole heap into each worker."""
    gc.freeze()
    for signum in (signal.SIGINT, signal.SIGTERM):
        signal.signal(signum, signal.SIG_DFL)
    die_with_parent(signal.SIGKILL, parent)


class Dirty:
    def __init__(self, step, input_kinds, store=None, own_line=False, *, calculation=None):
        from bake.shared import manifest
        self.step, self.input_kinds, self.own_line = step, list(input_kinds), own_line
        store_mod._note("s", step)
        self._own = store is None
        self.store = store if store is not None else Store(store_path())
        db = self.store.db
        row = db.execute("SELECT code, seen FROM step WHERE name=?", (step,)).fetchone()
        self.known = row is not None
        self.cursor = row[1] if row else -1
        seq = db.execute("SELECT value FROM meta WHERE name='seq'").fetchone()
        self.read_seq = int(seq[0]) if seq else 0
        self._read = Tx(db, 0)
        self.run = code_ran.step(step, calculation=calculation) if calculation else code_ran.step(step)
        self.run.__enter__()
        self._ended = weakref.finalize(self, self.run.__exit__, None, None, None)
        try:
            self._begin(step, row, db, manifest.static_code(step), manifest.step_data(step))
        except BaseException:
            self._ended()
            if self._own:
                self.store.close()
            raise

    def _begin(self, step, row, db, static, data):
        self.code = code_ran.Kept(self._read, step, row[0] if row else None, static, data)
        self.all = not self.code.fresh()
        self._row_key = self.code.key
        self._changed = None
        self.puts, self.removals = {}, {}
        self.counts = {"changed": 0, "same": 0, "removed": 0}
        self._held = {}
        self._held_key, self._drop_held, self._holding, self._last = None, False, False, None
        self.resuming = False
        held = db.execute("SELECT code, seen, read, whole FROM held WHERE name=?", (step,)).fetchone()
        if held is not None:
            kept = code_ran.Kept(self._read, step, held[0], static, data)
            self._held_key = kept.key
            if kept.fresh() and not any(self._read.moved(kind, held[2], self.read_seq) for kind in self.input_kinds):
                self.code, self.cursor, self.all = kept, held[1], bool(held[3])
                self.resuming = True
                for kind, key in db.execute("SELECT kind, key FROM held_key WHERE name=?", (step,)):
                    self._held.setdefault(kind, set()).add(key)
            else:
                self._drop_held, self.all = True, True

    def _moved(self):
        if self._changed is None:
            self._changed = {kind: self._read.moved(kind, self.cursor, self.read_seq) for kind in self.input_kinds}
        return self._changed

    @property
    def skip(self):
        """True when the step need not run: its recorded code unchanged and none of its input kinds changed since its cursor."""
        return not self.all and not any(self._moved().values())

    def keys(self, kind):
        if kind not in self.input_kinds:
            raise KeyError("%s reads %s, not %s (declare it in input_kinds)" % (self.step, self.input_kinds, kind))
        return ALL if self.all else list(self._moved()[kind])

    def keys_or_all(self, kind):
        k = self.keys(kind)
        return self._read.keys(kind) if k is ALL else k

    def held(self, kind):
        """Every live key of a kind, sorted."""
        return self._read.keys(kind)

    def get_bytes(self, kind, key):
        return self._read.get_bytes(kind, key)

    def readers(self, kind, tokens):
        """Readers or members at the last completed run, before this run's pending writes and checkpoints."""
        return self._read.readers(kind, tokens)

    def all_bytes(self, kind):
        return self._read.all_bytes(kind)

    def kept_bytes(self, kind):
        """{key: bytes} of a kind's pieces as this step may read them back: none when the step's code changed or the store is new (every piece
        names the step's one code set)."""
        return {} if self.all else self._read.all_bytes(kind)

    def _owned(self, kind, key):
        owner = self._read._owner(kind)
        if owner is not None and owner != self.step:
            raise WrongOwner(kind, key, owner, self.step)
        if kind in self.input_kinds:
            raise WrongOwner(kind, key, "(input of %s)" % self.step, self.step)

    def put(self, kind, key, data):
        self._owned(kind, key)
        data = bytes(data) if isinstance(data, (bytes, bytearray, memoryview)) else canon(data)
        self.removals.pop((kind, key), None)
        self.puts[(kind, key)] = data

    def remove(self, kind, key):
        self._owned(kind, key)
        self.puts.pop((kind, key), None)
        self.removals[(kind, key)] = None

    def resumed(self, kind):
        """The keys of `kind` the stopped run this one takes up finished and put (module doc): kept as they are."""
        return set(self._held.get(kind, ()))

    def _write(self, tx):
        for (kind, key), data in sorted(self.puts.items()):
            tx.put_bytes(kind, key, data, self.step)
        for kind, key in sorted(self.removals):
            tx.remove(kind, key, self.step)
        if self._drop_held:
            tx.db.execute("DELETE FROM held_key WHERE name=?", (self.step,))

    def _count(self, puts):
        for name in self.counts:
            self.counts[name] += puts.get(name, 0)
        self.puts, self.removals = {}, {}

    def checkpoint(self, every=None):
        """Commit the puts and removals so far, and the code run so far, as this run's held pieces (module doc); not the cursor. At most one
        commit in `every` seconds (None: HOLD_S; 0: now); what waits is committed by the next one, by close() when the run stops (an
        error, SIGINT, SIGTERM) or by done(). Returns True when it committed."""
        if not self._holding:
            self._holding = True
            stop_on()
        now = time.monotonic()
        if self._last is not None and now - self._last < (HOLD_S if every is None else every):
            return False
        if not self.puts and not self.removals and self._held_key is not None and not self._drop_held:
            return False
        self._last = now
        with self.store.tx() as tx:
            keys = sorted(self.puts)
            gone = sorted(self.removals)
            self._write(tx)
            tx.db.executemany("INSERT OR IGNORE INTO held_key VALUES (?,?,?)", [(self.step, kind, key) for kind, key in keys])
            tx.db.executemany("DELETE FROM held_key WHERE name=? AND kind=? AND key=?", [(self.step, kind, key) for kind, key in gone])
            state = self.code.hold(tx, self.run)
            key = state.partition("|")[0]
            if self._held_key and self._held_key not in (key, self._row_key, self.code.key):
                code_ran.drop(tx, self.step, self._held_key)
            tx.db.execute("INSERT OR REPLACE INTO held VALUES (?,?,?,?,?)", (self.step, state, self.cursor, self.read_seq, int(bool(self.all))))
            got = dict(tx.puts)
        self._count(got)
        self._held_key, self._drop_held = key, False
        for kind, key in keys:
            self._held.setdefault(kind, set()).add(key)
        for kind, key in gone:
            self._held.get(kind, set()).discard(key)
        return True

    def done(self, *, indexes=None):
        """Puts, removals and the cursor in one transaction, the hold ended; returns {"changed", "same", "removed"} of the run (its
        checkpoints' too)."""
        with self.store.tx() as tx:
            self._write(tx)
            for kind, select in (indexes or {}).items():
                self._owned(kind, "")
                tx.refresh_index(kind, select, rebuild=self.all)
            self._end()
            state = self.code.settle(tx, self.run)
            final = state.partition("|")[0]
            for old in {self._row_key, self._held_key} - {None, "", final, self.code.key}:
                code_ran.drop(tx, self.step, old)
            tx.db.execute("DELETE FROM held WHERE name=?", (self.step,))
            tx.db.execute("DELETE FROM held_key WHERE name=?", (self.step,))
            tx.db.execute("INSERT OR REPLACE INTO step VALUES (?,?,?)", (self.step, state, self.read_seq))
            got = dict(tx.puts)
        self._count(got)
        counts = dict(self.counts)
        if not self.own_line:
            from bake.shared.common import log
            log("  %s %s" % (self.step, self.line(counts.get("same", 0), counts.get("changed", 0))))
        return counts

    def _end(self):
        self._ended()

    def line(self, read_back, redone):
        return self.code.line(read_back, redone)

    def base_current(self, step):
        """Whether step `step` (a base whose pieces this step copies into its own kinds) last ran with its current code and tables. The one freshness owner
        (Kept.fresh()) validates both channels; a copied piece brings both into the destination record."""
        row = self.store.db.execute("SELECT code FROM step WHERE name=?", (step,)).fetchone()
        if row is None:
            return False
        from bake.shared import manifest
        base = code_ran.Kept(self._read, step, row[0], self.code.static, manifest.step_data(step), join=False)
        if not base.fresh():
            return False
        self.run.take(base.recorded)
        data = {code_ran.path_of(name): sha for name, sha in base.dynamic.items()}
        data.update((os.path.join(manifest.PROJECT, name), sha) for name, sha in base.declared.items())
        code_ran._data_held(self.run, data)
        return True

    def close(self):
        """End the run; a run that holds (checkpoint()) and stopped before done() commits what it finished first."""
        if self._holding and (self.puts or self.removals):
            self.checkpoint(0)
        self._end()
        if self._own:
            self.store.close()
