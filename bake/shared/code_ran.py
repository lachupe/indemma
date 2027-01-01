"""The one code rule (PERF.91 B1, ADR 0314): which code a result ran, recorded at run time.

    with code_ran.step("paint") as run:     a step run in one process: the record restarts, its files are the code the step ran
        ...
        code_ran.code()                     {file name: sum}: this process's files since the step began, its forked workers' too

A record is the code that decides its step's output (ADR 0324): the files whose function started or resumed while it ran (sys.monitoring PY_START and
PY_RESUME, each code location once per restart) and the functions on the stack when it began (the callers: they decide what the step is handed; a
memo's fill takes none). A module's or a class's body is import time, not running, and so is a function started under an import or under the runner
(bake/folders.json `runner`, runner_files()): neither counts, except the main guard of the file a process runs as its entry (run_main()). A
release step's record is its freshness key (ADR 0355, bake/step_folders.py), with its INTERPRETER unit. Every function is switched off at its first start after a restart, counted or not, so a
call costs O(1): one started under an import or the runner restarts the events when that frame ends (_defer()), and a generator a record began in
restarts them when it resumes. The bake runs its code in one thread a process. The values a counted function or a module body reads are the import
rule's (close(): by the functions that ran, never a name a function that did not run reads, never an import that did not run), closed in the process
that ran the code. A forked worker inherits the monitoring and closes its own files (settle()): they reach every record running at the fork (the
step's spool). Records nest: a file joins every record running, except that a step record is a boundary for the step records outside it (a step's set
holds only the code that made its own pieces). native.library(name) hands its kernel's source to the record (kernel()). A memo (memo()) keeps the
files its fill ran and hands them to the running record on a hit. A result read back from a cache hands its recorded code (saw()). A file's sum is the
one of the text the process loaded: a file edited after its module's load (in a forked worker: the worker's own) is held as CHANGED, which no
later sum equals. A set never depends on what
the process ran before. The data files a module's body read while it was imported (directly or through a memo) join the separate data channel of every record
that module's code joins (IMPORT_DATA, hand_up()). A memo's entry keeps the data its fill read and hands it on at every hit to the records'
data channel and to the module being imported. Code sets contain only code; a step keys tables beside code and ingests per-room data (ADR 0356). A read is
the computation's or the runner's by whose(), the one rule bake/shared/reads.py keys by too: the runner's reads are no data of any module.
The audit hook (_opened()) sees reads from this module's import on, so the import of a module loaded before it is not seen: no module under
bake/ and no tools library reads data at import before this module is loaded (tests/test_bake_import_contracts.py, ImportReads, a ratchet
at 0); a tools script run as __main__ before it is held as UNKNOWN, a sum no file has, so no record holding it is ever read back. A set
never depends on the order the process imported its modules in."""
from __future__ import annotations

import ast
import collections
import contextlib
import hashlib
import inspect
import json
import os
import sys
import tempfile
import threading
import types

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
ROOTS = (os.path.join(PROJECT, "tools"), PROJECT)
OPTIMIZED = inspect.CO_OPTIMIZED
CHANGED = "changed while it ran"


def roots(root):
    return (root,) if isinstance(root, str) else tuple(root)


def name_of(path, root=ROOTS):
    full = os.path.abspath(path)
    held = [os.path.abspath(base) for base in roots(root) if full.startswith(os.path.abspath(base) + os.sep)]
    return os.path.relpath(full, max(held, key=len) if held else roots(root)[0]).replace(os.sep, "/")


def path_of(name, root=ROOTS):
    from bake.shared.data_sums import parted
    part = parted(name)
    for base in roots(root):
        if os.path.exists(os.path.join(base, part[0] if part else name)):
            return os.path.join(base, name)
    return os.path.join(roots(root)[0], name)


_STACK = []
_FILLS = []
_TOOL = []
_TOOL_LOCK = threading.RLock()
_RUNNER = []
_DISPATCH = set()
_ENTRY = []
IMPORTING = "<frozen importlib._bootstrap"


def run_as_entry(module):
    """A runner module this process runs as a step's entry (bake/shared/step_record.py): it is that step's code, its reads and its files
    the step's own, never the runner's. Before the first runner_files()."""
    if _RUNNER:
        raise RuntimeError("code_ran: run_as_entry(%s) after runner_files()" % module)
    _ENTRY.append(module)


MAIN = (0, "__main__")
_MAIN = set()


def run_main(path):
    """The file this process runs as __main__ (bake/shared/step_record.py): its main guard's body is the step's code, so the file joins every
    record running and the values that body reads count (MAIN, close())."""
    held = _real(path)
    _MAIN.add(held)
    _BODIES[held] = _guard_lines(held)
    pid = os.getpid()
    for run in receivers():
        use = _under(run, held)
        if use is not None:
            run.ran.add(use)
            _held(run, use, pid)


def runner_files():
    """The files of the runner (bake/folders.json `runner`): the code that runs, records or stores a step and decides none of its output. No record
    holds them."""
    if not _RUNNER:
        _MAKING.append(True)
        try:
            from bake.shared import step_rows
            found = set()
            doc = step_rows.read(PROJECT)
            dispatch = doc["runner"].get("dispatch", ())
            for name in step_rows.runner(doc):
                if name in _ENTRY:
                    continue
                base = os.path.join(PROJECT, *name.split("."))
                for path in (base + ".py", os.path.join(base, "__init__.py")):
                    if os.path.isfile(path):
                        found.add(_real(path))
                        if name in dispatch:
                            _DISPATCH.add(_real(path))
            _RUNNER.append(frozenset(found))
        finally:
            _MAKING.pop()
    return _RUNNER[0]


_MAKING = []
LIBRARIES = tuple(sorted({os.path.abspath(p) + os.sep for p in (sys.prefix, sys.base_prefix, sys.exec_prefix, os.path.dirname(os.__file__)) if p}))
NOBODY, MACHINERY, COMPUTATION = 0, 1, 2
_FOR_CALLER = set()
_WHOSE = {}


def for_caller(function):
    """A runner function that reads for its caller (a sum of the files it is handed): its reads are the caller's, the next frame out decides
    (whose())."""
    _FOR_CALLER.add(function.__code__)
    return function


def whose(frame, own=None):
    """Whose a read made at `frame` is: the nearest frame out from it that is no library's, no for_caller() function's and not of the file
    `own` (the recorder's own module, whose frames are nobody's) decides: MACHINERY where it is the runner's (runner_files(); a read while
    the runner's files are looked up is the runner's too), COMPUTATION where it is any other code's, NOBODY where there is none. The one rule
    of whose a read is, for the data recordings (bake/shared/reads.py) and the import data (_opened())."""
    if _MAKING:
        return MACHINERY
    while frame is not None:
        code = frame.f_code
        if code not in _FOR_CALLER:
            filename = code.co_filename
            held = _WHOSE.get(filename)
            if held is None:
                held = _WHOSE[filename] = _whose_file(filename)
            if held != NOBODY and (own is None or _real(filename) != own):
                return held
        frame = frame.f_back
    return NOBODY


def _whose_file(filename):
    if filename.startswith("<") or filename.startswith(LIBRARIES):
        return NOBODY
    return MACHINERY if _real(filename) in runner_files() else COMPUTATION


def _spool(path, line):
    data = (line + "\n").encode()
    handle = os.open(path, os.O_WRONLY | os.O_APPEND)
    try:
        written = os.write(handle, data)
    finally:
        os.close(handle)
    if written != len(data):
        raise OSError("short write to the code-ran spool %s: %d of %d bytes" % (path, written, len(data)))


def receivers():
    """The records a file that runs now joins: the innermost step record, the non-step records running (a story pass, a cache's making) and
    nothing of a step record outside the innermost one."""
    out, step_taken = [], False
    for run in reversed(_STACK):
        if run.boundary:
            if step_taken:
                continue
            step_taken = True
        out.append(run)
    return out


def source_stamp(path):
    stat = os.stat(path)
    return stat.st_dev, stat.st_ino, stat.st_ctime_ns, stat.st_mtime_ns, stat.st_size


def _stamp(path):
    try:
        return source_stamp(path)
    except OSError:
        return None


_LOADED = {}


def _load(path):
    if not path.startswith("<") and not path.startswith(LIBRARIES):
        held = _real(path)
        _LOADED[held] = _stamp(held)


def _joined(path):
    return _LOADED.get(_real(path)) or _stamp(path)


def _spool_file(run, path, stamp):
    _spool(run.spool, "file\t%s\t%s" % (json.dumps(stamp), path))


def _under(run, path):
    if path.startswith(run.under):
        held = path
    elif os.path.isabs(path):
        return None
    else:
        held = _real(path)
        if not held.startswith(run.under):
            return None
    return None if held in runner_files() else held


def _held(run, use, pid):
    if use not in run.files:
        run.files.add(use)
        run.stamps.setdefault(use, _joined(use))
        if run.spool is not None and pid != run.owner:
            _spool_file(run, use, run.stamps[use])


def _code_key(code):
    return code.co_filename, code


def _ran(run, use, code, pid):
    run.ran.add(use)
    run.codes[_code_key(code)] = code
    _held(run, use, pid)


def _stack(frame):
    out = []
    while frame is not None:
        out.append(frame)
        frame = frame.f_back
    out.reverse()
    return out


def _boundary(run, frame):
    """The frame whose call made `frame` (a function that starts) not the code of `run`'s step, None when it is: the outermost frame of an import
    or of the runner (runner_files()) between `frame` and the stack `run` began on. A module's body (import time: its values are the import
    rule's job, close()) and what a runner function calls (the step's machinery) are not code the record's step ran. A dispatcher is excluded itself but invokes the calculation."""
    begun, runner, found = run.begun, runner_files(), None
    frame = frame.f_back
    while frame is not None:
        if frame in begun:
            return found
        path = frame.f_code.co_filename
        if path.startswith(IMPORTING) or (_real(path) in runner and _real(path) not in _DISPATCH):
            found = frame
        frame = frame.f_back
    return found


_PENDING = set()
_WATCHED = set()
_RESUMERS = collections.Counter()
GENERATING = inspect.CO_GENERATOR | inspect.CO_COROUTINE | inspect.CO_ASYNC_GENERATOR


def _defer(frame):
    """A function that started under `frame` (_boundary()) is switched off like every other: while `frame` runs, each call of it in this thread is
    under `frame` too. When `frame` returns, yields or unwinds, the events restart (_left()), so a later call from the step is seen."""
    if frame in _PENDING:
        return
    with _TOOL_LOCK:
        if not _TOOL or frame in _PENDING:
            return
        _PENDING.add(frame)
        code = frame.f_code
        key = _code_key(code)
        if key not in _WATCHED:
            _WATCHED.add(key)
            monitoring = sys.monitoring
            monitoring.set_local_events(_TOOL[0], code, monitoring.events.PY_RETURN | monitoring.events.PY_YIELD)


def _restart():
    _PENDING.clear()
    sys.monitoring.restart_events()


def _left(code, offset, value):
    if _PENDING:
        frame = sys._getframe(1)
        if frame in _PENDING:
            _restart()


def _started(code, offset):
    monitoring = sys.monitoring
    key = _code_key(code)
    resumer = key in _RESUMERS
    if resumer and _PENDING:
        _restart()
    path = code.co_filename
    if not code.co_flags & OPTIMIZED or path.startswith("<"):
        return monitoring.DISABLE
    pid, frame = os.getpid(), None
    for run in receivers():
        if key in run.codes:
            continue
        use = _under(run, path)
        if use is None:
            continue
        frame = frame if frame is not None else sys._getframe(1)
        held = _boundary(run, frame)
        if held is None:
            _ran(run, use, code, pid)
        else:
            _defer(held)
    return None if resumer else monitoring.DISABLE


def _use_tool():
    monitoring = sys.monitoring
    with _TOOL_LOCK:
        if not _TOOL:
            for tool in range(5, 0, -1):
                if monitoring.get_tool(tool) is None:
                    monitoring.use_tool_id(tool, "mume code ran")
                    monitoring.register_callback(tool, monitoring.events.PY_START, _started)
                    monitoring.register_callback(tool, monitoring.events.PY_RESUME, _started)
                    monitoring.register_callback(tool, monitoring.events.PY_RETURN, _left)
                    monitoring.register_callback(tool, monitoring.events.PY_YIELD, _left)
                    monitoring.register_callback(tool, monitoring.events.PY_UNWIND, _left)
                    _TOOL.append(tool)
                    break
            else:
                raise RuntimeError("code ran: no free sys.monitoring tool id")
        _restart()
        monitoring.set_events(_TOOL[0], monitoring.events.PY_START | monitoring.events.PY_RESUME | monitoring.events.PY_UNWIND)


def _release_tool():
    with _TOOL_LOCK:
        if _TOOL and not _STACK:
            monitoring = sys.monitoring
            monitoring.clear_tool_id(_TOOL[0])
            monitoring.free_tool_id(_TOOL[0])
            _TOOL.clear()
            _PENDING.clear()
            _WATCHED.clear()


class Run:
    """One record. `files`: every file it holds (absolute paths); `ran`: those whose code ran in this process while it was open, or that were
    calling when it began, `codes` those functions' code objects (the import rule closes them by these, close()); the rest were handed over
    already closed (saw(), a forked worker's spool). `stamps`: each file's identity and timestamps when its module was loaded, or when it
    joined where no load was seen. `begun`: the stack's frames when it began, held while it runs: a function started under it while an import
    runs is import time. `sets`: the code sets of kept entries compared while it was the innermost record (hit()), each with its files, None
    where one differs."""

    def __init__(self, name, root=ROOTS, spooled=True, boundary=False, callers=True, data=False, release=False, calculation=None):
        self.name = name
        self.data = {}
        self.filling = data
        self.boundary = boundary
        self.release = release
        self.callers = callers
        self.calculation = calculation
        self.root = tuple(_real(base) for base in roots(root))
        self.under = tuple(base + os.sep for base in self.root)
        self.files = set()
        self.ran = set()
        self.codes = {}
        self.handed = set()
        self.stamps = {}
        self.sets = {}
        self.spooled = spooled
        self.spool = None
        self.joined = 0
        self.owner = os.getpid()
        self.closing = None
        self.summed = None
        self.begun = frozenset()
        self.resumers = []

    def __enter__(self):
        frames = _stack(sys._getframe(1))
        first = 0
        if self.calculation is not None:
            path = _real(self.calculation)
            first = next((i for i in reversed(range(len(frames))) if _real(frames[i].f_code.co_filename) == path), None)
            if first is None:
                raise ValueError("calculation is not on the active stack: %s" % path)
        if self.spooled:
            from bake.shared import paths, reads
            handle, self.spool = tempfile.mkstemp(prefix="code-ran-", suffix=reads.CODE_SPOOL_SUFFIX, dir=paths.scratch())
            os.close(handle)
        runner_files()
        self.begun = frozenset(frames)
        self.resumers = [_code_key(f.f_code) for f in frames if f.f_code.co_flags & GENERATING]
        _RESUMERS.update(self.resumers)
        _STACK.append(self)
        if self.filling:
            _FILLS.append(self)
        _use_tool()
        if self.callers:
            self._take_stack(frames[first:])
        return self

    def _take_stack(self, frames):
        """The callers: the functions on the stack when the record begins decide what the record's code is handed."""
        pid = os.getpid()
        for frame in frames:
            code = frame.f_code
            if code.co_flags & OPTIMIZED and not code.co_filename.startswith("<"):
                use = _under(self, code.co_filename)
                if use is not None:
                    _ran(self, use, code, pid)

    def __exit__(self, *exc):
        self.begun = frozenset()
        if self in _STACK:
            _STACK.remove(self)
            if self in _FILLS:
                _FILLS.remove(self)
            _RESUMERS.subtract(self.resumers)
            for key in self.resumers:
                if key in _RESUMERS and _RESUMERS[key] <= 0:
                    del _RESUMERS[key]
            if _STACK:
                _restart()
            else:
                _release_tool()
        if self.spool is not None:
            self._join_spool(final=True)
            os.remove(self.spool)
            self.spool = None
        return False

    def _join_spool(self, final=False):
        if self.spool is None or not os.path.exists(self.spool):
            return
        handle = os.open(self.spool, os.O_RDONLY)
        try:
            os.lseek(handle, self.joined, os.SEEK_SET)
            data = b"".join(iter(lambda: os.read(handle, 1 << 20), b""))
        finally:
            os.close(handle)
        whole = data.rfind(b"\n") + 1
        if final and whole != len(data):
            raise ValueError("partial line left in the code-ran spool %s at byte %d: a worker died mid-write" % (self.spool, self.joined + whole))
        self.joined += whole
        for raw in data[:whole].split(b"\n")[:-1]:
            line = raw.decode()
            if line.startswith("data\t"):
                _merge_data(self.data, json.loads(line[5:]))
            elif line.startswith("file\t"):
                stamp, path = line[5:].split("\t", 1)
                stamp = tuple(json.loads(stamp) or ()) or None
                self.files.add(path)
                if self.stamps.setdefault(path, stamp) != stamp:
                    self.stamps[path] = CHANGED
                    self.summed = None
            elif line:
                raise ValueError("a line of no kind in the code-ran spool %s: %r" % (self.spool, line))

    def take(self, recorded, root=ROOTS):
        """A recorded code set ({file name: sum}) joins this record alone: the code that made a piece this record's step copies."""
        pid = os.getpid()
        for name in recorded:
            path = os.path.realpath(path_of(name, root))
            if path.startswith(self.under):
                _held(self, path, pid)

    def hand_up(self):
        """Every file of the record closed by the import rule (close()), in a forked worker handed to the records of the parent that run."""
        if os.getpid() == self.owner:
            self._join_spool()
        state = (len(self.files), len(self.ran), len(self.codes), _GENERATION[0])
        if self.closing is not None and self.closing[0] == state:
            return self.closing[1]
        closed = close(self.ran, self.root, self.codes.values()) | (self.files - self.ran)
        closed = {path for path in closed if path not in runner_files()}
        for path in closed:
            _data_held(self, IMPORT_DATA.get(path, {}))
        for path in closed:
            self.stamps.setdefault(path, _joined(path))
        if os.getpid() != self.owner:
            for run in receivers():
                if run.spool is not None and run.owner != os.getpid():
                    for path in closed - run.files:
                        _spool_file(run, path, self.stamps[path])
                    run.files.update(closed)
                    _data_held(run, self.data)
        self.closing = (state, closed)
        return closed

    def code(self):
        closed = self.hand_up()
        if self.summed is None or self.summed[0] != len(closed):
            held = sums(closed, self.root)
            for path in closed:
                if self.stamps.get(path) != _stamp(path):
                    held[name_of(path, self.root)] = CHANGED
            self.summed = (len(closed), held)
        return dict(self.summed[1])

    def data_sums(self):
        """The read-time data sums by absolute path, CHANGED where a version no longer holds; found layers use their view."""
        from bake.shared.data_sums import holds
        self.hand_up()
        return {path: sha if holds(path, sha) else CHANGED for path, sha in sorted(self.data.items())}

    def handed_data(self):
        """{path: sum at the reading} of every data file the record holds: opened while it ran, read when a module it ran was imported, or handed on
        by a memo or a kept result. A kept result names them beside its recording (bake/shared/surface_resume.py making())."""
        self.hand_up()
        return dict(self.data)

    def tables(self):
        """The project data a step keys beside code, excluding per-room inputs."""
        from bake.shared import manifest
        return {name_of(path, self.root): sha for path, sha in self.data_sums().items()
                if path.startswith(self.under) and not manifest.per_room_data(path, self.root[-1])}

    def layers(self):
        """The per-room inputs this record's data holds, which tables() leaves out, by name: also those a kept result or a memo handed on."""
        from bake.shared import manifest
        from bake.shared.data_sums import parted
        self.hand_up()
        return sorted(name_of(path, self.root) for path in self.data if not parted(path) and manifest.per_room_data(path, self.root[-1]))


def tables_now(held, root=ROOTS):
    """The sums now of a record's tables ({name: held sum}, named as its code is, from the same roots): a table held by the found layer's
    view by the view, a part of a keyed table (bake/shared/keyed_table.py) by that part, a per-room input never."""
    from bake.shared import call_cache, manifest, reads
    from bake.shared.data_sums import parted
    out = {}
    for name, sha in held.items():
        path = path_of(name, root)
        if not manifest.per_room_data(path):
            if sha.startswith("list:"):
                reads.touch(path, "l")
                out[name] = call_cache.list_sha(path)
            else:
                viewed = sha.startswith("read:")
                reads.touch(path, "v" if viewed or parted(path) else "f")
                out[name] = call_cache.file_sha(path, viewed=viewed)
    return out


def step(name, root=ROOTS, *, calculation=None):
    """The record of a step run in this process, from its entry on. A step record is a boundary: the files an inner step record sees stay out of
    the step records outside it. A calculation that keys every argument by value can start its caller list at its own entry file."""
    return Run(name, root, boundary=True, calculation=calculation)


def span(name, root=ROOTS, release=False, callers=True):
    """A record that is not a step (a story pass, a cache's making): it takes the files of every step and span running inside it, and, but for
    `callers` False, those of the functions on the stack when it begins."""
    return Run(name, root, release=release, callers=callers)


def current():
    return _STACK[-1] if _STACK else None


def code():
    """{file name: sum} of the innermost record running, None when none runs."""
    run = current()
    return run.code() if run is not None else None


def settle():
    """In a forked worker: close the innermost record's files by the import rule here, where the code ran, and hand the additions up to
    the records of the parent that run (the spool). Nothing in the process that began the record."""
    run = current()
    if run is not None and os.getpid() != run.owner:
        run.hand_up()


def files_now():
    """The code files the innermost record has seen so far (in a forked worker: its parent's at the fork and its own since), sorted;
    None when none runs."""
    run = current()
    return sorted(run.files) if run is not None else None


def _handoff_receivers(module):
    if module is None:
        return receivers()
    return [run for run in _FILLS if any(frame.f_code.co_name == "<module>" and _real(frame.f_code.co_filename) == module
                                        for frame in run.begun)]


def saw(files, once=False):
    """Code that shaped a result without running here (a result read back): `files`, the files its making ran, join every record running.
    `once` (a frozenset): each record takes it one time, however often a memo hands it over."""
    module = _importing(sys._getframe(1)) if _import_running() else None
    for run in _handoff_receivers(module):
        if once:
            if files in run.handed:
                continue
            run.handed.add(files)
        pid = os.getpid()
        for path in files:
            if path.startswith(run.under):
                _held(run, path, pid)


def saw_set(recorded, root=ROOTS):
    """saw() of a recorded code set ({file name: sum}) as keep() and sums() make it."""
    saw([os.path.realpath(path_of(name, root)) for name in recorded])


def hit(recorded, root=ROOTS):
    """Whether a kept entry whose making recorded the code set `recorded` may be read back: it has a set (an entry without one is redone), every
    file of it has its sum, and the code of its making joins the records running, at every hit. The one check of a cache hit. A set is compared
    once a record: the innermost record running holds the answer and ends with it, and with no record running every call compares. A file that
    changes while the record runs stays CHANGED in it (Run.code()), because it joined with its stamp when the set was compared."""
    if not recorded:
        return False
    running = receivers()
    held = running[0].sets if running else {}
    key = frozenset(recorded.items()), roots(root)
    if key not in held:
        held[key] = [os.path.realpath(path_of(name, root)) for name in recorded] if unchanged(recorded, root) else None
    if held[key] is None:
        return False
    saw(held[key])
    return True


INTERPRETER = "python interpreter"


def interpreter():
    """The interpreter unit of a step's record (INTERPRETER): the Python and numpy versions a code key hashed (manifest.versions())."""
    from bake.shared import manifest
    return manifest.versions()


def _differs(name, held, root, machine=True):
    if name == INTERPRETER:
        return machine and held != interpreter()
    path = path_of(name, root)
    return held == "missing" or not os.path.isfile(path) or _sum_of(path, root) != held


def changed_files(recorded, root=ROOTS, machine=True):
    """The names of `recorded`'s files whose sum differs now (a missing one counts), sorted; its INTERPRETER unit when the interpreter differs,
    unless `machine` is False (NEEDS BAKE, bake/needs.py: the machine that asks is not the one that baked)."""
    return sorted(name for name, held in recorded.items() if _differs(name, held, root, machine))


def kernel(path):
    """A C or C++ kernel's source the running code compiles and loads: it joins every record running."""
    saw([os.path.realpath(path)])


SOURCE_CACHE = "source-sums.json"
_FILE_SUMS = {}
_SOURCE_SUMS = None


@contextlib.contextmanager
def source_cache(work):
    """Reuse Python syntax sums only for byte-identical source and the same normalizer, under the runner's bake lock."""
    global _SOURCE_SUMS
    from bake.shared import manifest, paths
    path = os.path.join(work, SOURCE_CACHE)
    with open(manifest.__file__, "rb") as handle:
        version = sys.version + hashlib.file_digest(handle, "sha256").hexdigest()
    old = paths.read_json(path, missing_ok=True, default={})
    previous = _SOURCE_SUMS
    _SOURCE_SUMS = dict(old.get("sums", {})) if old.get("version") == version else {}
    try:
        yield
        if _SOURCE_SUMS and (version != old.get("version") or old.get("sums") != _SOURCE_SUMS):
            os.makedirs(work, exist_ok=True)
            paths.write_json(path, {"version": version, "sums": _SOURCE_SUMS})
    finally:
        _SOURCE_SUMS = previous


def _sum_of(path, root):
    from bake.shared import manifest
    stamp = source_stamp(path)
    held = _FILE_SUMS.get(path)
    if held is not None and held[0] == stamp:
        return held[1]
    key = None
    if _SOURCE_SUMS is not None and path.endswith(".py"):
        with open(path, "rb") as handle:
            key = hashlib.file_digest(handle, "sha256").hexdigest()
    digest = _SOURCE_SUMS.get(key) if key else None
    if digest is None:
        digest = hashlib.sha256(manifest.source_bytes(path, root)).hexdigest()
        if key and source_stamp(path) == stamp:
            _SOURCE_SUMS[key] = digest
    _FILE_SUMS[path] = (stamp, digest)
    return digest


def sums(files, root=ROOTS):
    """{file name: sum} of `files` as a code key reads them (a module's syntax tree without docstrings, so a comment edit keeps the sum;
    another file's bytes); a missing file's sum is "missing"."""
    out = {}
    for path in sorted(files):
        out[name_of(path, root)] = _sum_of(path, root) if os.path.isfile(path) else "missing"
    return out


def unchanged(recorded, root=ROOTS):
    """Whether every file of `recorded` ({file name: sum}) has its sum now; a file that is gone counts as changed."""
    return not any(_differs(name, held, root) for name, held in recorded.items())


def set_key(recorded):
    return hashlib.sha256(json.dumps(recorded, sort_keys=True, separators=(",", ":")).encode()).hexdigest()


def kind_of(step_name):
    return step_name + ".code"


def keep(tx, step_name, recorded):
    """Put a step run's code set in the store as `<step>.code` under the set's hash; returns that key, which a piece names. The set is
    bookkeeping: the transaction's counts of changed, same and removed pieces do not take it."""
    key = set_key(recorded)
    counts = dict(tx.puts)
    tx.put(kind_of(step_name), key, recorded, step_name)
    tx.puts.update(counts)
    return key


def drop(tx, step_name, key):
    counts = dict(tx.puts)
    tx.remove(kind_of(step_name), key, step_name)
    tx.puts.update(counts)


def load(tx, step_name, key):
    return tx.get(kind_of(step_name), key) if key else None


DATA_SUM = 16


def data_state(parts):
    """The data field of a step's state: `table=sum` of each table ({table: sha256}), sorted, joined by commas; a sum cut to DATA_SUM."""
    return ",".join("%s=%s" % (rel, sha[:DATA_SUM]) for rel, sha in sorted(parts.items()))


def data_changed(held, now):
    """The tables whose `table=sum` differs between two data fields (data_state()), sorted: one gone, added or with another sum."""
    def parts(field):
        return dict(item.rpartition("=")[::2] for item in field.split(",") if item)
    old, new = parts(held), parts(now)
    return sorted(rel for rel in set(old) | set(new) if old.get(rel) != new.get(rel))


class Kept:
    """The code state a step keeps in the store: `<set key>|<static key>|<data>`, the key of the code set its last run recorded, the key of the
    code no run records (manifest.static_code(): a mixed step's Godot reach) and the step's data key (manifest.step_data(): its tables, each
    named with its sum). `state` is None for a store that never ran the step. `current`: the recorded set has every sum it had and the static
    key is the same: the code is the one that made its pieces. Data is never code: `data_current` says whether the tables are the same, and a
    step whose tables changed runs (fresh() is False) with its code still current. A step's pieces all name its one set, so a set that changed
    makes all of them redone; a run that redid only some pieces adds its files to the set it found current (settle()), so the set always
    covers every piece. A fourth field lists the recorded data paths, so the next run checks their sums before deciding freshness. `parts`: with
    the code current, the moved tables when each is a part of a keyed table (data_sums.parted()), else None; a step that keeps who read each
    part redoes only its readers (bake/inputs/transform.py moved_parts())."""

    def __init__(self, tx, step_name, state, static="", data=None, join=True):
        self.step, self.static = step_name, static
        self.declared = dict(data or {})
        self.new = state is None
        key, _, rest = (state or "").partition("|")
        held, _, fields = rest.partition("|")
        held_data, _, dynamic = fields.partition("|")
        recorded_data = dict(item.rpartition("=")[::2] for item in held_data.split(",") if item)
        self.dynamic = tables_now({name: recorded_data.get(name, "") for name in json.loads(dynamic)} if dynamic else {})
        self.data = data_state(dict(self.dynamic, **self.declared))
        self.key = key
        self.recorded = load(tx, step_name, key)
        self.current = not self.new and bool(dynamic) and held == static and bool(self.recorded) and unchanged(self.recorded)
        self.tables = data_changed(held_data, self.data)
        self.data_current = not self.new and not self.tables and not any(name.endswith(UNKNOWN) for name in self.dynamic)
        self.parts = self.tables if self.current and self.tables and not self._whole_moved() else None
        if (self.fresh() or self.parts) and join:
            saw_set(self.recorded)
            _handed({path_of(name): sha for name, sha in self.dynamic.items()})
        if self.new:
            self.why = "new"
        elif held != static:
            self.why = "the Godot reach"
        elif not dynamic:
            self.why = "no data channel recorded"
        elif not self.recorded:
            self.why = "no set kept"
        elif not self.current:
            self.why = ", ".join(changed_files(self.recorded)[:4]) or "none"
        elif any(name.endswith(UNKNOWN) for name in self.dynamic):
            self.why = "unknown import data"
        else:
            self.why = "data: " + ", ".join(self.tables[:4]) if self.tables else "none"

    @classmethod
    def of(cls, tx, step_name, state, join=True):
        """The Kept of store step `step_name` from its manifest row: its static code key and its data key (bake/shared/manifest.py)."""
        from bake.shared import manifest
        return cls(tx, step_name, state, manifest.static_code(step_name), manifest.step_data(step_name), join=join)

    def _whole_moved(self):
        from bake.shared.data_sums import parted
        return any(name.endswith(UNKNOWN) for name in self.dynamic) or not all(parted(name) for name in self.tables)

    def fresh(self):
        """Whether the step's pieces were made by this code from these tables: its code current and its data the same."""
        return self.current and self.data_current

    def settle(self, tx, run):
        """Keep the code set after `run` (the step's record, ended): the found set joined with what ran when it was current, else what ran. Returns
        the state to store (the step row's code). Without a set the next run makes every piece again: the log says so, with the reason."""
        from bake.shared.common import log
        state = self.hold(tx, run)
        key = state.partition("|")[0]
        if not key:
            moved = [name_of(path) for path, sha in run.data_sums().items() if sha == CHANGED]
            log("  %s: NO CODE SET KEPT, the next run makes every piece again: %s" % (self.step, "%d files were read and then changed or removed: %s" % (
                len(moved), ", ".join(moved[:4])) if moved else "no code was recorded"))
        if self.key and self.key != key:
            drop(tx, self.step, self.key)
        self.key = key
        return state

    def hold(self, tx, run):
        """The state settle() would keep, its set put and nothing dropped: the code of a run still going (the step's checkpoint, bake/shared/dirty.py)."""
        ran = run.code()
        kept = dict(self.recorded, **ran) if self.current and self.recorded else ran
        dynamic = dict(self.dynamic if self.current else {}, **run.tables())
        self.data = data_state(dict(dynamic, **self.declared))
        valid = CHANGED not in run.data_sums().values()
        return "%s|%s|%s|%s" % (keep(tx, self.step, kept) if kept and valid else "", self.static, self.data, json.dumps(sorted(dynamic)))

    def line(self, read_back, redone):
        """The step's one line: how many of its pieces were read back and how many were redone for the code or the data, and which files."""
        if self.new or self.fresh():
            return "code: %d pieces read back, %d redone for code" % (read_back, 0)
        return "code: %d pieces read back, %d redone for %s (files: %s)" % (read_back, redone, "code" if not self.current else "data", self.why)


IMPORT_DATA = collections.defaultdict(dict)
NOT_DATA = (".py", ".pyc", ".pyi", ".so")
UNKNOWN = " (import data unknown)"
TOOLS = os.path.join(os.path.realpath(PROJECT), "tools") + os.sep
_GENERATION = [0]
_BODIES = {}
_FOUND = {}
_LOCKS = getattr(sys.modules.get("_frozen_importlib"), "_module_locks", None)


def _guard_lines(path):
    """The lines of the main guard's body (_main_guard()) of the file at `path`: the entry's code, not its import."""
    with open(path, "rb") as handle:
        tree = ast.parse(handle.read(), path)
    return frozenset(line for node in tree.body if _main_guard(node) for child in node.body
                     for line in range(child.lineno, (child.end_lineno or child.lineno) + 1))


def _import_running():
    """Whether a module's body may be running under an import now, without walking the stack: the import machinery holds a module's lock
    (every thread's: a False is sure, a True is checked by _importing()), or the body of the file this process runs as its entry (run_main())
    runs outside its main guard, or that body's frame is not found yet."""
    if _LOCKS is None or _LOCKS:
        return True
    for path, guard in _BODIES.items():
        frame = _FOUND.get(path)
        if frame is None or frame.f_lineno not in guard:
            return True
    return False


def _importing(frame):
    """The module whose body runs under an import at `frame` (its file), None when none does: the innermost module body that the import
    machinery called, or the body of the entry (run_main(), run by exec, not by an import) outside its main guard."""
    while frame is not None:
        code = frame.f_code
        if code.co_name == "<module>":
            path = code.co_filename
            if frame.f_back is not None and frame.f_back.f_code.co_filename.startswith(IMPORTING):
                return None if path.startswith("<") else _real(path)
            held = _real(path) if _BODIES and not path.startswith("<") else None
            if held in _BODIES:
                _FOUND[held] = frame
                if frame.f_lineno not in _BODIES[held]:
                    return held
        frame = frame.f_back
    return None


def _merge_data(held, data):
    changed = {}
    for path, sha in data.items():
        value = sha if path not in held or held[path] == sha else CHANGED
        if held.get(path) != value:
            held[path] = changed[path] = value
    return changed


def _read_data(path):
    from bake.shared.data_sums import read_sha
    return {path: read_sha(path)}


def _import_data(data, module):
    if module is not None and _merge_data(IMPORT_DATA[module], data):
        _GENERATION[0] += 1


def _data_held(run, data):
    added = _merge_data(run.data, data)
    if added and run.spool is not None and os.getpid() != run.owner:
        _spool(run.spool, "data\t" + json.dumps(added))


def _handed(data, parts=None):
    if not data:
        return
    module = _importing(sys._getframe(1)) if _import_running() else None
    for run in _handoff_receivers(module):
        _data_held(run, data)
    _import_data(data, module)
    _parts_read(data, parts)


_LOOSE = []


def _parts_read(data, parts=None):
    reads = sys.modules.get("bake.room_rules.room_facts.reads")
    active = reads is not None and bool(reads._STACK)
    if not active and not _LOOSE:
        return
    if parts is None:
        from bake.shared.data_sums import parted
        parts = [name for name in map(name_of, data) if parted(name)]
    if not parts:
        return
    if active:
        reads.touch_all(parts)
    else:
        _LOOSE[-1].update(parts)


@contextlib.contextmanager
def loose_parts():
    """The parts a step's compute reads with no room's reads open: they feed every room, so a move of one makes the step whole again."""
    found = set()
    _LOOSE.append(found)
    try:
        yield found
    finally:
        _LOOSE.pop()


def _opened(event, args):
    """A data file the computation opens for reading while a memo fills or a module's body is imported: it joins the memo fills running and
    the module's IMPORT_DATA. The runner's reads (whose()) are no data. A module's body that starts keeps its file's stamp (_load())."""
    if event == "exec" and args[0].co_name == "<module>":
        _load(args[0].co_filename)
    if event != "open" or _MAKING or not (_STACK or _import_running()):
        return
    file, mode, flags = args
    if not isinstance(file, (str, bytes)) or (any(c in mode for c in "wax+") if isinstance(mode, str) else bool(flags & (os.O_WRONLY | os.O_RDWR))):
        return
    path = os.path.abspath(os.fsdecode(file))
    if path.endswith(NOT_DATA) or not os.path.isfile(path):
        return
    from bake.shared.data_sums import SYSTEM
    if path.startswith(SYSTEM):
        return
    caller = sys._getframe(1)
    if whose(caller) == MACHINERY:
        return
    held = _read_data(path)
    module = _importing(caller) if _import_running() else None
    for run in _handoff_receivers(module):
        _data_held(run, held)
    _import_data(held, module)


def _loaded_before():
    """The release code loaded before this module, whose imports the audit hook did not see: a tools script, the file this process runs as
    __main__ under tools/, is held as UNKNOWN (close()). A module under bake/ and a tools library (a tools module imported by name) read
    no data before this module was loaded (tests/test_bake_import_contracts.py, ImportReads). The rest of the checkout (tests) is no
    release's code. Every module loaded by then keeps its file's stamp as of now (_load())."""
    for module in list(sys.modules.values()):
        source = getattr(module, "__file__", None)
        if isinstance(source, str) and source.endswith(".py"):
            _load(source)
    path = entry_file()
    if path.startswith(TOOLS):
        IMPORT_DATA[path][path + UNKNOWN] = UNKNOWN


def entry_file():
    """The real path of the file this process runs as __main__, "" where it runs none."""
    path = getattr(sys.modules.get("__main__"), "__file__", None)
    return _real(path) if isinstance(path, str) else ""


_REAL = {}


def _real(path):
    real = _REAL.get(path)
    if real is None:
        real = _REAL[path] = os.path.realpath(path)
    return real


_loaded_before()
sys.addaudithook(_opened)


def _modules_by_file():
    out = {}
    for module in list(sys.modules.values()):
        path = getattr(module, "__file__", None)
        if isinstance(module, types.ModuleType) and path:
            out.setdefault(_real(path), module)
    return out


def _binding(node, alias, package):
    if isinstance(node, ast.Import):
        if alias.asname:
            return alias.asname, ("module", alias.name)
        head = alias.name.split(".")[0]
        return head, ("module", head)
    base = node.module or ""
    if node.level:
        parts = (package or "").split(".") if package else []
        if node.level > len(parts):
            return None
        parts = parts[:len(parts) - (node.level - 1)]
        base = ".".join(parts + ([base] if base else []))
    return (alias.asname or alias.name, ("from", base, alias.name)) if alias.name != "*" else None


def _bindings(tree, package):
    """The imports of `tree` by the scope Python binds them in, as _references() names scopes (None: the module, its main guard and a class
    body in it; a function's or a lambda's (first line, name)), and each scope's enclosing one, MAIN's the module: ({scope: {name: [binding, ...]}}, {scope: parent}). A name bound twice in
    one scope (two branches, a class body) keeps every binding. An import of a name a function declares `global` binds in the module."""
    out, parents = collections.defaultdict(lambda: collections.defaultdict(list)), {}

    def visit(node, scope, declared):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            inner = (min([node.lineno] + [d.lineno for d in node.decorator_list]), node.name)
            if inner != scope:
                parents.setdefault(inner, scope)
            names = _globals_of(node.body)
            for child in node.body:
                visit(child, inner, names)
            return
        if isinstance(node, ast.Lambda):
            inner = (node.lineno, "<lambda>")
            if inner != scope:
                parents.setdefault(inner, scope)
            visit(node.body, inner, frozenset())
            return
        if isinstance(node, (ast.Import, ast.ImportFrom)):
            for alias in node.names:
                held = _binding(node, alias, package)
                where = None if held is not None and held[0] in declared else scope
                if held is not None and held[1] not in out[where][held[0]]:
                    out[where][held[0]].append(held[1])
            return
        for child in ast.iter_child_nodes(node):
            visit(child, scope, declared)

    parents[MAIN] = None
    for node in tree.body:
        visit(node, None, frozenset())
    return out, parents


def _globals_of(body):
    """The names a function's own body declares `global` (not those of the functions and lambdas inside it)."""
    names, todo = set(), list(body)
    while todo:
        node = todo.pop()
        if isinstance(node, ast.Global):
            names.update(node.names)
        elif not isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda, ast.ClassDef)):
            todo.extend(ast.iter_child_nodes(node))
    return frozenset(names)


def _bound(bindings, name, scope):
    """The bindings a read of `name` in `scope` sees: those of the innermost scope out from it that binds the name."""
    held, parents = bindings
    seen = set()
    while scope not in seen:
        if name in held.get(scope, {}):
            return held[scope][name]
        seen.add(scope)
        scope = parents.get(scope)
    return []


def _references(tree):
    """(name, attributes, scope, called) of every name `tree` reads: scope None where the module's or a class's body reads it (import time), else
    the (first line, name) of the innermost function or lambda that reads it, as its code object has them (co_firstlineno, co_name); called
    when the name is called there (a call's function, a decorator). getattr, hasattr and setattr with a literal name read as the dotted name
    (_literal_attribute())."""
    out = []

    def chain(node):
        attrs = []
        while isinstance(node, ast.Attribute):
            attrs.append(node.attr)
            node = node.value
        return (node.id, list(reversed(attrs))) if isinstance(node, ast.Name) else (None, None)

    def visit(node, scope, called=False):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda)):
            decorators = getattr(node, "decorator_list", [])
            for d in decorators:
                visit(d, scope, True)
            visit(node.args, scope)
            if getattr(node, "returns", None) is not None:
                visit(node.returns, scope)
            inner = (min([node.lineno] + [d.lineno for d in decorators]), getattr(node, "name", "<lambda>"))
            body = node.body if isinstance(node.body, list) else [node.body]
            for child in body:
                visit(child, inner)
            return
        if isinstance(node, ast.ClassDef):
            for d in node.decorator_list:
                visit(d, scope, True)
            for child in node.bases + node.keywords + node.body:
                visit(child, scope)
            return
        if isinstance(node, ast.Call):
            literal = _literal_attribute(node)
            name, attrs = chain(node.args[0]) if literal is not None else (None, None)
            if name is not None:
                out.append((name, attrs + [literal], scope, called))
                for child in node.args[1:] + node.keywords:
                    visit(child, scope)
                return
            visit(node.func, scope, True)
            for child in node.args + node.keywords:
                visit(child, scope)
            return
        if isinstance(node, ast.Attribute) and isinstance(node.ctx, ast.Load):
            name, attrs = chain(node)
            if name is not None:
                out.append((name, attrs, scope, called))
                return
        if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Load):
            out.append((node.id, [], scope, called))
            return
        for child in ast.iter_child_nodes(node):
            visit(child, scope)

    for node in tree.body:
        if _main_guard(node):
            visit(node.test, None)
            for child in node.body:
                visit(child, MAIN)
            for child in node.orelse:
                visit(child, None)
        else:
            visit(node, None)
    return out


ATTRIBUTE_CALLS = ("getattr", "hasattr", "setattr")


def _literal_attribute(call):
    """The attribute name of getattr, hasattr or setattr called with a literal name (`getattr(x, "a")`), read as the dotted `x.a` is; else
    None."""
    if (isinstance(call.func, ast.Name) and call.func.id in ATTRIBUTE_CALLS and len(call.args) >= 2 and isinstance(call.args[1], ast.Constant)
            and isinstance(call.args[1].value, str)):
        return call.args[1].value
    return None


def _main_guard(node):
    """`if __name__ == "__main__":` at a module's top: its body runs only when the module is the process's entry (scope MAIN, which counts in
    the file run_main() names), never at an import; its `else` runs at an import."""
    test = node.test if isinstance(node, ast.If) else None
    return (isinstance(test, ast.Compare) and isinstance(test.left, ast.Name) and test.left.id == "__name__" and len(test.ops) == 1
            and isinstance(test.ops[0], ast.Eq) and len(test.comparators) == 1 and isinstance(test.comparators[0], ast.Constant)
            and test.comparators[0].value == "__main__")


def _is_code(value):
    return inspect.isroutine(value) or inspect.isclass(value)


_PARSED = {}
_MISSING = object()


def _parsed(path, module):
    stamp = (source_stamp(path), getattr(module, "__package__", None))
    held = _PARSED.get(path)
    if held is not None and held[0] == stamp:
        return held[1], held[2]
    with open(path, "rb") as handle:
        tree = ast.parse(handle.read(), path)
    bindings, references = _bindings(tree, stamp[1]), _references(tree)
    _PARSED[path] = (stamp, bindings, references)
    return bindings, references


def imported_owners(path, module, modules=None, ran=frozenset(), boot=frozenset()):
    """The modules (their files) whose values `path` (the file of `module`, loaded) reads besides calling their code: the import rule, as
    (owners, booted). `ran`: the (first line, name) of the functions of `path` that ran in the record; `boot`: those that ran at import (a
    module's or a class's body called them, booted() below). A name bound to a module counts that module however a function of `ran` or `boot`
    or the body uses it (Phase A records per file, ADR 0355). A name `path` imports from module X, or an attribute of an imported module X (or
    of a class), counts X when it is a value (a constant, a table, an object; not a function, a class or a module) that a function of `ran`
    or of `boot` reads or that the module's body reads. A function or a class the module's body or a `boot` function reads was made before
    the record: its module counts; one they call ran at import, and it is `booted` (_codes_of()), so the closure follows its body as import
    time too. A name read by a function that did not run, or bound by an import that did not run here, counts nothing. The rest is
    code, recorded when it runs."""
    modules = _modules_by_file() if modules is None else modules
    bindings, references = _parsed(path, module)
    owners, booted = set(), set()
    for name, attrs, scope, called in references:
        at_import = scope is None or scope in boot
        if not at_import and scope not in ran:
            continue
        held = _bound(bindings, name, scope)
        if not held:
            made = getattr(module, name, _MISSING) if called and at_import and not attrs else _MISSING
            if _is_code(made):
                booted.update(_codes_of(made))
            continue
        for bound in held:
            _owner_of(bound, attrs, at_import, called, modules, owners, booted)
    return owners, booted


def _from_binding(bound):
    """(value, owner, selectors) of a `from X import name` binding, the one rule of what an import selects: the submodule X.name when the
    import finds it (no module selects it), else X's attribute `name`, X selecting it ([(X, name)])."""
    owner = sys.modules.get(bound[1])
    value = sys.modules.get(bound[1] + "." + bound[2])
    if value is not None:
        return value, owner, []
    return (getattr(owner, bound[2], _MISSING) if owner is not None else _MISSING), owner, [(owner, bound[2])]


def _resolve(bound, attrs):
    """(value, owner, selectors, reached) of a name bound by `bound` read with `attrs`: the value, the module that holds it, every (module, name)
    that selected on the way (_from_binding(), and each attribute read from a module), and every module the name and its attributes reach
    (the bound module itself included), whatever the value turns out to be or whether it is there."""
    if bound[0] == "module":
        value = owner = sys.modules.get(bound[1])
        selectors = []
        if value is None:
            return _MISSING, None, [], []
    else:
        value, owner, selectors = _from_binding(bound)
        if value is _MISSING:
            return _MISSING, None, [], []
    reached = []
    for attr in attrs:
        if value is _MISSING:
            break
        if isinstance(value, types.ModuleType):
            reached.append(value)
            owner = value
            selectors.append((owner, attr))
        elif isinstance(value, type):
            owner = sys.modules.get(value.__module__, owner)
        else:
            break
        value = getattr(value, attr, _MISSING)
    if isinstance(value, types.ModuleType):
        reached.append(value)
    return value, owner, selectors, reached


def _owner_of(bound, attrs, at_import, called, modules, owners, booted):
    """The import rule for one binding `bound` of a name read with `attrs` (imported_owners()): every module the name reaches, however it is used
    (an argument, a getattr target, an attribute read that finds nothing), with every module that selected it on the way (_resolve(): each
    module an attribute is read from, with the chain of `from X import name` each re-exports through); then the module that makes a value
    it reads. A name whose binding is not there was bound by an import that did not run: nothing. A function's or a class's own module is
    recorded when it runs. A module used as a value, whose read the record cannot resolve, brings every module it re-exports from
    (_re_exports_of())."""
    value, owner, selectors, reached = _resolve(bound, attrs)
    if value is _MISSING and not reached:
        return
    for module in reached:
        path = getattr(module, "__file__", None)
        if path:
            owners.add(_real(path))
    if reached and (value is _MISSING or isinstance(value, types.ModuleType)):
        owners.update(_re_exports_of(reached[-1], modules, set()))
    made = getattr(sys.modules.get(getattr(value, "__module__", None) or ""), "__file__", None) if _is_code(value) else None
    for held in selectors:
        owners.update(_selected(*held, modules) - ({_real(made)} if made else set()))
    if value is _MISSING or isinstance(value, types.ModuleType):
        return
    if _is_code(value):
        if not at_import and not isinstance(value, type):
            return
        owner = sys.modules.get(getattr(value, "__module__", None) or "", owner)
        if called and at_import:
            booted.update(_codes_of(value))
    target = getattr(owner, "__file__", None)
    if target:
        owners.add(_real(target))


def _re_exports_of(module, modules, seen):
    """The files of the modules `module`'s module-level `from X import name` bindings take their names from (_from_binding()), and their
    re-exports in turn: a module used as a value (handed on, held, read by a name the record cannot see) may be read for any of them."""
    path = getattr(module, "__file__", None)
    if not path or not str(path).endswith(".py"):
        return set()
    out = set()
    for name, bounds in _parsed(_real(path), module)[0][0].get(None, {}).items():
        for bound in bounds:
            if bound[0] != "from":
                continue
            value, _owner, selectors = _from_binding(bound)
            if isinstance(value, types.ModuleType) and getattr(value, "__file__", None):
                out.add(_real(value.__file__))
            for source, held in selectors:
                if source is not None and getattr(source, "__file__", None):
                    out |= {_real(source.__file__)} | _re_exported(source, held, modules, seen)
    return out


def _selected(module, name, modules):
    """The files of the modules a read of `module.name` is selected by: `module` and those it re-exports `name` from."""
    path = getattr(module, "__file__", None)
    return ({_real(path)} if path else set()) | _re_exported(module, name, modules, set())


def _re_exported(module, name, modules, seen):
    """The files of the modules `module` imports `name` from by attribute, and those they import it from in turn (_from_binding(): a submodule
    the import finds is selected by no module): a value read as `module.name` is made where the chain of `from X import name` ends, not only
    in `module`."""
    path = getattr(module, "__file__", None)
    if not path or (path, name) in seen or not str(path).endswith(".py"):
        return set()
    seen.add((path, name))
    out = set()
    for bound in _parsed(_real(path), module)[0][0].get(None, {}).get(name, ()):
        if bound[0] == "from":
            for source, held in _from_binding(bound)[2]:
                if source is not None and getattr(source, "__file__", None):
                    out |= {_real(source.__file__)} | _re_exported(source, held, modules, seen)
    return out


def _codes_of(value):
    """The code objects a call at import runs first: a function's own; a class's __new__, __init__ and __post_init__."""
    if inspect.isclass(value):
        return [code for name in ("__new__", "__init__", "__post_init__") for code in _codes_of_function(getattr(value, name, None))]
    return _codes_of_function(value)


def _codes_of_function(value):
    code = getattr(inspect.unwrap(value), "__code__", None) if callable(value) else None
    return [_code_key(code)] if isinstance(code, types.CodeType) else []


_CLOSED = {}


def _scopes(codes):
    out = collections.defaultdict(set)
    for code in codes:
        out[_real(code.co_filename)].add((code.co_firstlineno, code.co_name))
    return out


def close(files, root=ROOTS, codes=()):
    """`files` closed by the import rule in this process (the process that ran the code), `codes` the code objects that ran there: the files under
    `root` as a set. Kept by the files, the codes, the root and the modules loaded, each name with its module object (a memo's fills close the
    same few files thousands of times a step; a module imported, removed or put back since, or import data recorded since, makes another key)."""
    codes = tuple(codes)
    key = (frozenset(files), frozenset(map(_code_key, codes)), roots(root), frozenset(sys.modules.items()), frozenset(_MAIN),
           _GENERATION[0])
    held = _CLOSED.get(key)
    if held is None:
        held = _CLOSED[key] = frozenset(_close(files, root, codes))
    return set(held)


def _close(files, root, codes=()):
    root = tuple(_real(base) for base in roots(root))
    under = tuple(base + os.sep for base in root)
    modules = _modules_by_file()
    scopes = _scopes(codes)
    for held in _MAIN:
        scopes[held].add(MAIN)
    boot = collections.defaultdict(set)
    runner = runner_files()
    out = {_real(p) for p in files}
    queue = sorted(out)
    while queue:
        path = queue.pop()
        module = modules.get(path)
        if module is None or path in runner or not path.endswith(".py") or not os.path.isfile(path):
            continue
        owners, booted = imported_owners(path, module, modules, scopes.get(path, frozenset()), frozenset(boot[path]))
        for owner in owners:
            if owner.startswith(under) and owner not in out:
                out.add(owner)
                queue.append(owner)
        for filename, code in booted:
            if filename.startswith("<"):
                continue
            held = _real(filename)
            scope = (code.co_firstlineno, code.co_name)
            if held.startswith(under) and scope not in boot[held]:
                boot[held].add(scope)
                out.add(held)
                queue.append(held)
    return out


CacheInfo = collections.namedtuple("CacheInfo", "hits misses maxsize currsize")


def _reads():
    """bake/shared/reads.py, which imports this module; None while it is being imported (a memo filled by a module it imports) and where it cannot
    be (a tool on the standard library alone, as tools/layout_editor/export.py), so nothing records there."""
    held = sys.modules.get("bake.shared.reads")
    if held is None:
        try:
            from bake.shared import reads as held
        except ImportError:
            return None
    return held if hasattr(held, "recording") else None


def _looked_again(rows):
    from bake.shared import reads
    for kind, path in rows:
        reads.touch(path, kind)


class _Memo:
    def __init__(self, fn, maxsize, key):
        self.fn, self.maxsize, self.key = fn, maxsize, key
        self.entries = collections.OrderedDict()
        self.hits = self.misses = 0
        self.__wrapped__ = fn
        self.__name__ = getattr(fn, "__name__", "memo")
        self.__doc__ = fn.__doc__

    def __call__(self, *args, **kwargs):
        key = self.key(*args, **kwargs) if self.key else (args, tuple(sorted(kwargs.items())))
        entry = self.entries.get(key)
        if entry is not None:
            if self.maxsize is not None:
                self.entries.move_to_end(key)
            self.hits += 1
            saw(entry[2], once=True)
            _handed(entry[3], entry[4])
            if entry[5]:
                _looked_again(entry[5])
            return entry[1]
        self.misses += 1
        reads = _reads()
        with (reads.recording() if reads else contextlib.nullcontext()) as looked, Run(
                self.__name__, sum((run.root for run in _STACK), ()) or ROOTS, spooled=False, callers=False, data=True) as fill:
            value = self.fn(*args, **kwargs)
        files = frozenset(fill.hand_up())
        data = fill.data_sums()
        if data:
            from bake.shared.data_sums import parted
            parts = tuple(name for name in map(name_of, data) if parted(name))
        else:
            parts = ()
        if CHANGED not in data.values():
            self.entries[key] = ((args, kwargs), value, files, data, parts, reads.unhanded(looked, data) if reads else ())
        saw(files, once=True)
        _handed(data, parts)
        if self.maxsize is not None:
            while len(self.entries) > self.maxsize:
                self.entries.popitem(last=False)
        return value

    def cache_clear(self):
        self.entries.clear()
        self.hits = self.misses = 0

    def cache_info(self):
        return CacheInfo(self.hits, self.misses, self.maxsize, len(self.entries))


_MEMOS = []


def memo(maxsize=None, key=None):
    """A memo of a function's values by its arguments (or by `key(*args)`; the entry holds the arguments, so an id() key stays valid):
    the files its fill ran are kept with the entry and handed to the running record on every hit, and what its fill looked for and did not
    open (reads.unhanded()) to the reads recordings running. The one memo of the bake: a bare
    functools.lru_cache or a module-level dict filled by a function hides code from the record of a later piece. maxsize: entries
    kept, the oldest used leaves first (None: all)."""
    def wrap(fn):
        made = _Memo(fn, maxsize, key)
        _MEMOS.append(made)
        return made
    return wrap


def clear_memos():
    for made in _MEMOS:
        made.cache_clear()
