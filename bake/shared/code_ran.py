"""The one code rule (PERF.91 B1, ADR 0314): which code a result ran, recorded at run time.

    with code_ran.step("paint") as run:     a step run in one process: the record restarts, its files are the code the step ran
        ...
        code_ran.code()                     {file name: sum}: this process's files since the step began, its forked workers' too

A record holds the files of functions that start or resume while it runs (sys.monitoring PY_START and PY_RESUME, each code location
once per restart), and the files on the stack when it begins. The import rule (close()) adds modules whose values those files read.
A forked worker inherits the monitoring and reports each observed source identity in a framed spool. A strict record also
requires a completed dependency report from each managed worker.
Records nest. A step record is a boundary for the step records outside it.
native.library(name) hands its kernel's source to the record (kernel()). A memo (memo()) keeps the files its fill ran and hands them to
the running record on a hit. A result read back from a cache hands its recorded code (saw()). A file's sum is the one it had when it joined the
record: a file edited while the record ran cannot produce a reusable code set."""
from __future__ import annotations

import ast
import collections
import functools
import hashlib
import inspect
import json
import os
import sys
import tempfile
import types

from bake.shared import worker_report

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
    for base in roots(root):
        if os.path.exists(os.path.join(base, name)):
            return os.path.join(base, name)
    return os.path.join(roots(root)[0], name)


def import_hook_files():
    files = []
    for hook in (*sys.meta_path, *sys.path_hooks):
        source = hook if inspect.isroutine(hook) or isinstance(hook, type) else type(hook)
        path = getattr(sys.modules.get(getattr(source, "__module__", None)), "__file__", None)
        if path and os.path.isfile(path):
            files.append(os.path.realpath(path))
    return tuple(files)


_STACK = []
_TOOL = []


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


def _stamp(path):
    try:
        stat = os.stat(path)
    except OSError:
        return None
    return stat.st_dev, stat.st_ino, stat.st_size, stat.st_mtime_ns, stat.st_ctime_ns


def _under(run, path):
    if path.startswith(run.under):
        return path
    if os.path.isabs(path):
        return None
    resolved = os.path.realpath(path)
    return resolved if resolved.startswith(run.under) else None


def _held(run, path, pid, expected=None):
    run.files.add(path)
    if path not in run.stamps or expected is not None:
        stamp = _stamp(path)
        run._observe(path, stamp)
        if expected is not None and not _matches(path, expected):
            run.reject(path)
        if run.spool is not None and pid != run.owner:
            run._report(["source", path, stamp])


def _started(code, offset):
    monitoring = sys.monitoring
    path = code.co_filename
    function = code.co_flags & OPTIMIZED
    if path.startswith("<") or not (function or code.co_name == "<module>"):
        return monitoring.DISABLE
    pid = os.getpid()
    for run in receivers():
        if run.runtime is not None:
            run.source(path, pid)
        elif function:
            use = _under(run, path)
            if use is not None:
                _held(run, use, pid)
    return monitoring.DISABLE


def _strict_runs():
    return [run for run in receivers() if run.runtime is not None]


def unkeyed(reason):
    for run in _strict_runs():
        run.reject(reason)


def native_kernel(name, library):
    for run in _strict_runs():
        if not run.runtime.covers_kernel(name, library):
            run.reject("native kernel " + name)


def _called(code, offset, target, arg):
    if isinstance(target, (types.FunctionType, types.MethodType)):
        return
    active = _strict_runs()
    if not active:
        return
    if isinstance(target, functools.partial):
        target = target.func
        if isinstance(target, (types.FunctionType, types.MethodType)):
            return
    ctypes = sys.modules.get("_ctypes")
    if ctypes is not None and isinstance(target, ctypes.CFuncPtr):
        for run in active:
            if not run.runtime.covers_native_call(target):
                run.reject("foreign native call")
        return
    bound = getattr(target, "__self__", None)
    if bound is sys.monitoring:
        return
    owner = getattr(target, "__objclass__", None)
    if owner is None:
        owner = type(bound) if bound is not None and not isinstance(bound, types.ModuleType) else type(target)
    name = getattr(target, "__module__", None) or getattr(owner, "__module__", None)
    module = sys.modules.get(name)
    spec = getattr(module, "__spec__", None)
    if spec is not None and spec.origin in ("built-in", "frozen"):
        return
    path = getattr(module, "__file__", None)
    for run in active:
        if path is None:
            run.reject("unidentified callable " + str(name) + "." + str(getattr(target, "__name__", type(target).__name__)))
        else:
            run.source(path, os.getpid())


def _audit(event, args):
    if event == "ctypes.call_function":
        for run in _strict_runs():
            if not run.runtime.covers_native_address(args[0]):
                run.reject(event)
    elif event in ("ctypes.dlopen", "ctypes.dlsym", "mmap.__new__", "subprocess.Popen",
                   "_posixsubprocess.fork_exec", "os.posix_spawn", "os.exec", "os.system", "os.forkpty"):
        unkeyed(event)
    elif event == "import" and isinstance(args[1], str) and args[1].endswith(".so"):
        for run in _strict_runs():
            run.source(args[1], os.getpid())


def _use_tool():
    monitoring = sys.monitoring
    if not _TOOL:
        for tool in range(5, 0, -1):
            if monitoring.get_tool(tool) is None:
                monitoring.use_tool_id(tool, "mume code ran")
                monitoring.register_callback(tool, monitoring.events.PY_START, _started)
                monitoring.register_callback(tool, monitoring.events.PY_RESUME, _started)
                monitoring.register_callback(tool, monitoring.events.CALL, _called)
                _TOOL.append(tool)
                break
        else:
            raise RuntimeError("code ran: no free sys.monitoring tool id")
    monitoring.restart_events()
    events = monitoring.events.PY_START | monitoring.events.PY_RESUME
    if any(run.runtime is not None for run in _STACK):
        events |= monitoring.events.CALL
    monitoring.set_events(_TOOL[0], events)


def _release_tool():
    if _TOOL:
        monitoring = sys.monitoring
        monitoring.set_events(_TOOL[0], 0)
        monitoring.register_callback(_TOOL[0], monitoring.events.PY_START, None)
        monitoring.register_callback(_TOOL[0], monitoring.events.PY_RESUME, None)
        monitoring.register_callback(_TOOL[0], monitoring.events.CALL, None)
        monitoring.free_tool_id(_TOOL[0])
        _TOOL.clear()


def _before_fork():
    if worker_report.token() is None:
        for run in receivers():
            if run.runtime is not None:
                run.reject("unmanaged fork")


def _after_fork():
    watched = receivers()
    if watched:
        sys.monitoring.restart_events()
        for run in watched:
            run._take_stack(sys._getframe(1))


sys.addaudithook(_audit)


if hasattr(os, "register_at_fork"):
    os.register_at_fork(before=_before_fork, after_in_child=_after_fork)


class Run:
    """One record: `files` (absolute paths) the code of this process ran since it began (in a forked worker: its parent's at the fork too),
    `stamps` each source identity when it joined."""

    def __init__(self, name, root=ROOTS, spooled=True, boundary=False, runtime=None):
        self.name = name
        self.boundary = boundary
        self.root = tuple(os.path.realpath(base) for base in roots(root))
        self.under = tuple(base + os.sep for base in self.root)
        self.files = set()
        self.handed = set()
        self.stamps = {}
        self.pending = set()
        self.report_failed = False
        self.report_offset = 0
        self.spooled = spooled
        self.spool = None
        self.owner = os.getpid()
        self.runtime = runtime
        self.seen_paths = set()
        self.unseen = set()

    def __enter__(self):
        if self.spooled:
            from bake.shared import paths, reads
            handle, self.spool = tempfile.mkstemp(prefix="code-ran-", suffix=reads.CODE_SPOOL_SUFFIX, dir=paths.scratch())
            os.close(handle)
            if self.runtime is not None:
                reads.machinery()
        _STACK.append(self)
        if self.runtime is not None and not self.runtime.complete:
            self.reject("unresolved solve runtime")
        _use_tool()
        self._take_stack(sys._getframe(1))
        return self

    def _take_stack(self, frame):
        pid = os.getpid()
        while frame is not None:
            code = frame.f_code
            path = code.co_filename
            if not path.startswith("<"):
                if self.runtime is not None:
                    self.source(path, pid)
                elif code.co_flags & OPTIMIZED:
                    use = _under(self, path)
                    if use is not None:
                        _held(self, use, pid)
            frame = frame.f_back

    def source(self, path, pid):
        if path in self.seen_paths:
            return
        self.seen_paths.add(path)
        path = os.path.realpath(path)
        if path.startswith(self.under):
            _held(self, path, pid)
        elif not self.runtime.covers(path):
            self.reject(path)

    def __exit__(self, *exc):
        owns_report = self.spool is not None and os.getpid() == self.owner
        if owns_report:
            self._join_spool()
        if self in _STACK:
            _STACK.remove(self)
        if _STACK:
            _use_tool()
        else:
            _release_tool()
        if owns_report:
            try:
                os.remove(self.spool)
            except FileNotFoundError:
                self.reject("missing code report")
            self.spool = None
        return False

    def reject(self, reason):
        if reason not in self.unseen:
            self.unseen.add(reason)
            if self.spool is not None and os.getpid() != self.owner:
                self._report(["unseen", reason])

    def _report(self, row):
        if not worker_report.append(self.spool, row):
            self.report_failed = True
            self.unseen.add("incomplete code report")

    def _observe(self, path, stamp):
        self.files.add(path)
        if self.stamps.setdefault(path, stamp) != stamp or stamp is None:
            self.reject(path)

    def _join_spool(self):
        if self.spool is None or self.report_failed:
            return
        try:
            self.report_offset, rows = worker_report.take(self.spool, self.report_offset)
            for row in rows:
                if isinstance(row, list) and len(row) == 2 and row[0] == "unseen" and isinstance(row[1], str):
                    self.unseen.add(row[1])
                elif (isinstance(row, list) and len(row) == 3 and row[0] == "source"
                      and isinstance(row[1], str) and _under(self, row[1]) == row[1]
                      and (row[2] is None or isinstance(row[2], list) and len(row[2]) == 5
                           and all(type(value) is int for value in row[2]))):
                    _, path, stamp = row
                    self._observe(path, tuple(stamp) if stamp is not None else None)
                else:
                    raise ValueError("invalid code report")
        except (OSError, ValueError):
            self.report_failed = True
            self.reject("incomplete code report")

    def take(self, recorded, root=ROOTS):
        """Join the identities that made a kept piece."""
        for name, expected in recorded.items():
            path = os.path.realpath(path_of(name, root))
            if path.startswith(self.under):
                _held(self, path, os.getpid(), expected)
            elif self.runtime is not None and not self.runtime.covers(path):
                self.reject(path)

    def close_imports(self):
        outside = None if self.runtime is None else lambda path: self.source(path, os.getpid())
        try:
            closed = close(self.files, self.root, outside=outside)
        except (OSError, SyntaxError):
            self.reject("unreadable import dependencies")
            return set()
        for path in closed - self.stamps.keys():
            self.stamps[path] = _stamp(path)
            if self.spool is not None and os.getpid() != self.owner:
                self._report(["source", path, self.stamps[path]])
        return closed

    def code(self):
        if os.getpid() == self.owner:
            self._join_spool()
        closed = self.close_imports()
        if self.unseen or (os.getpid() == self.owner and self.pending):
            return {}
        held = {}
        for path in sorted(closed):
            stamp = self.stamps[path]
            if stamp is None or _stamp(path) != stamp:
                self.reject(path)
                return {}
            try:
                value = _sum_of(path)
            except (OSError, SyntaxError):
                self.reject(path)
                return {}
            if _stamp(path) != stamp:
                self.reject(path)
                return {}
            name = name_of(path, self.root)
            if name in held and held[name] != value:
                self.reject(path)
                return {}
            held[name] = value
        return held


def step(name, root=ROOTS, *, runtime=None):
    """The record of a step run in this process, from its entry on. A step record is a boundary: the files an inner step record sees stay out of
    the step records outside it."""
    if runtime is None:
        runtime = next((run.runtime for run in reversed(_STACK) if run.runtime is not None), None)
    return Run(name, root, boundary=True, runtime=runtime)


def span(name, root=ROOTS, *, runtime=None):
    """Record all nested work. A resolved runtime enables strict dependency coverage."""
    return Run(name, root, runtime=runtime)


def current():
    return _STACK[-1] if _STACK else None


def code():
    """{file name: sum} of the innermost record running, None when none runs."""
    run = current()
    return run.code() if run is not None else None


def settle():
    """Close each inherited record's imports where the worker ran them."""
    inherited = [run for run in receivers() if os.getpid() != run.owner]
    runtimes = {run.runtime for run in inherited if run.runtime is not None}
    for run in inherited:
        run.close_imports()
    for runtime in runtimes:
        if not runtime.worker_holds():
            unkeyed("worker solve runtime changed")
    if any(run.report_failed or run.spool is None for run in inherited):
        return None
    return tuple(run.spool for run in inherited)


def files_now():
    """The code files the innermost record has seen so far (in a forked worker: its parent's at the fork and its own since), sorted;
    None when none runs."""
    run = current()
    return sorted(run.files) if run is not None else None


def saw(files, once=False):
    """Code that shaped a result without running here (a result read back): `files`, the files its making ran, join every record running.
    `once` (a frozenset): each record takes it one time, however often a memo hands it over."""
    for run in receivers():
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
    for run in receivers():
        run.take(recorded, root)


def hit(recorded, root=ROOTS):
    """Whether a kept entry whose making recorded the code set `recorded` may be read back: it has a set (an entry without one is redone), every
    file of it has its sum now, and the code of its making joins the records running (saw_set()). The one check of a cache hit."""
    if not unchanged(recorded, root):
        return False
    saw_set(recorded, root)
    return True


def changed_files(recorded, root=ROOTS):
    """The names of `recorded`'s files whose sum differs now (a missing one counts), sorted."""
    out = []
    for name, held in recorded.items():
        path = path_of(name, root)
        if not _matches(path, held):
            out.append(name)
    return sorted(out)


def kernel(path):
    """A C or C++ kernel's source the running code compiles and loads: it joins every record running."""
    saw([os.path.realpath(path)])


_FILE_SUMS = {}


def _sum_of(path):
    from bake.shared import manifest
    stamp = _stamp(path)
    if stamp is None:
        raise FileNotFoundError(path)
    held = _FILE_SUMS.get(path)
    if held is not None and held[0] == stamp:
        return held[1]
    source = manifest.source_bytes(path)
    digest = hashlib.sha256(source).hexdigest()
    if _stamp(path) != stamp:
        raise OSError("the source changed while it was hashed")
    _FILE_SUMS[path] = stamp, digest
    return digest


def _matches(path, expected):
    try:
        return _sum_of(path) == expected
    except (OSError, SyntaxError):
        return False


def sums(files, root=ROOTS):
    """{file name: sum} of `files` as a code key reads them (a module's syntax tree without docstrings, so a comment edit keeps the sum;
    another file's bytes); a missing file's sum is "missing"."""
    out = {}
    for path in sorted(files):
        try:
            out[name_of(path, root)] = _sum_of(path)
        except (OSError, SyntaxError):
            out[name_of(path, root)] = "missing"
    return out


def unchanged(recorded, root=ROOTS):
    """Whether the nonempty code record still holds for all its files."""
    return bool(recorded) and all(_matches(path_of(name, root), held) for name, held in recorded.items())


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


class Kept:
    """The code state a step keeps in the store: `<set key>|<static key>`, the key of the code set its last run recorded and the key of what no run
    records (manifest.static_code(): a mixed step's Godot reach). `state` is None for a store that never ran the step. `current`: the recorded
    set has every sum it had and the static key is the same. A step's pieces all name its one set, so a set that changed makes all of them
    redone; a run that redid only some pieces adds its files to the set it found current (settle()), so the set always covers every piece."""

    def __init__(self, tx, step_name, state, static="", join=True):
        self.step, self.static = step_name, static
        self.new = state is None
        key, _, held = (state or "").partition("|")
        self.key = key
        self.recorded = load(tx, step_name, key)
        self.current = not self.new and held == static and bool(self.recorded) and unchanged(self.recorded)
        if self.current and join:
            saw_set(self.recorded)
        if self.new:
            self.why = "new"
        elif held != static:
            self.why = "the Godot reach"
        elif not self.recorded:
            self.why = "no set kept"
        else:
            self.why = ", ".join(changed_files(self.recorded)[:4]) or "none"

    def settle(self, tx, run):
        """Keep the code set after `run` (the step's record, ended): the found set joined with what ran when it was current, else what ran. Returns
        the state to store (the step row's code)."""
        ran = run.code()
        kept = dict(self.recorded, **ran) if ran and self.current and self.recorded else ran
        key = keep(tx, self.step, kept) if kept else ""
        if self.key and self.key != key:
            drop(tx, self.step, self.key)
        self.key = key
        return key + "|" + self.static

    def line(self, read_back, redone):
        """The step's one line: how many of its pieces were read back and how many were redone for the code, and which files."""
        files = "" if self.current or self.new else " (files: %s)" % self.why
        return "code: %d pieces read back, %d redone for code%s" % (read_back, redone if not self.current else 0, files)


def _modules_by_file():
    out = {}
    for module in list(sys.modules.values()):
        path = getattr(module, "__file__", None)
        if isinstance(module, types.ModuleType) and path:
            out.setdefault(os.path.realpath(path), module)
    return out


def _bindings(tree, package):
    out = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                if alias.asname:
                    out[alias.asname] = ("module", alias.name)
                else:
                    head = alias.name.split(".")[0]
                    out[head] = ("module", head)
        elif isinstance(node, ast.ImportFrom):
            base = node.module or ""
            if node.level:
                parts = (package or "").split(".") if package else []
                if node.level > len(parts):
                    continue
                parts = parts[:len(parts) - (node.level - 1)]
                base = ".".join(parts + ([base] if base else []))
            for alias in node.names:
                if alias.name != "*":
                    out[alias.asname or alias.name] = ("from", base, alias.name)
    return out


def _references(tree):
    out = []

    def chain(node):
        attrs = []
        while isinstance(node, ast.Attribute):
            attrs.append(node.attr)
            node = node.value
        return (node.id, list(reversed(attrs))) if isinstance(node, ast.Name) else (None, None)

    def visit(node, at_import):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda)):
            for d in getattr(node, "decorator_list", []):
                visit(d, at_import)
            visit(node.args, at_import)
            if getattr(node, "returns", None) is not None:
                visit(node.returns, at_import)
            body = node.body if isinstance(node.body, list) else [node.body]
            for child in body:
                visit(child, False)
            return
        if isinstance(node, ast.Attribute) and isinstance(node.ctx, ast.Load):
            name, attrs = chain(node)
            if name is not None:
                out.append((name, attrs, at_import))
                return
        if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Load):
            out.append((node.id, [], at_import))
            return
        for child in ast.iter_child_nodes(node):
            visit(child, at_import)

    visit(tree, True)
    return out


def _is_code(value):
    return inspect.isroutine(value) or inspect.isclass(value)


_PARSED = {}


def _parsed(path, module):
    stamp = (_stamp(path), getattr(module, "__package__", None))
    held = _PARSED.get(path)
    if held is not None and held[0] == stamp:
        return held[1], held[2]
    with open(path, "rb") as handle:
        tree = ast.parse(handle.read(), path)
    bindings, references = _bindings(tree, stamp[1]), _references(tree)
    _PARSED[path] = (stamp, bindings, references)
    return bindings, references


def imported_owners(path, module, modules=None):
    """The modules (their files) whose values `path` (the file of `module`, loaded) reads besides calling their code: the import rule. A
    name `path` imports from module X, or an attribute of an imported module X, counts X when it is a value (a constant, a table, an
    object; not a function, a class or a module) wherever `path` reads it, and when it is a function or a class read at import time
    (it ran before the record started: its module, by its __module__). The rest is code, recorded when it runs."""
    modules = _modules_by_file() if modules is None else modules
    bindings, references = _parsed(path, module)
    owners = set()
    for name, attrs, at_import in references:
        bound = bindings.get(name)
        if bound is None:
            continue
        if bound[0] == "module":
            owner, value = sys.modules.get(bound[1]), sys.modules.get(bound[1])
        else:
            owner = sys.modules.get(bound[1])
            value = sys.modules.get(bound[1] + "." + bound[2]) or getattr(owner, bound[2], None)
        for attr in attrs:
            if not isinstance(value, types.ModuleType):
                break
            owner, value = value, getattr(value, attr, None)
        if isinstance(value, types.ModuleType) or value is None and owner is None:
            continue
        if _is_code(value):
            if not at_import:
                continue
            owner = sys.modules.get(getattr(value, "__module__", None) or "", owner)
        target = getattr(owner, "__file__", None)
        if target:
            owners.add(os.path.realpath(target))
    return owners


def close(files, root=ROOTS, *, outside=None):
    """`files` closed by the import rule in this process (the process that ran the code): the files under `root` as a set."""
    root = tuple(os.path.realpath(base) for base in roots(root))
    under = tuple(base + os.sep for base in root)
    modules = _modules_by_file()
    out = {os.path.realpath(p) for p in files}
    queue = sorted(out)
    while queue:
        path = queue.pop()
        module = modules.get(path)
        if module is None or not path.endswith(".py") or not os.path.isfile(path):
            continue
        for owner in imported_owners(path, module, modules):
            if owner.startswith(under):
                if owner not in out:
                    out.add(owner)
                    queue.append(owner)
            elif outside is not None:
                outside(owner)
    return out


CacheInfo = collections.namedtuple("CacheInfo", "hits misses maxsize currsize")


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
            self.entries.move_to_end(key)
            self.hits += 1
            saw(entry[2], once=True)
            return entry[1]
        self.misses += 1
        with Run(self.__name__, sum((run.root for run in _STACK), ()) or ROOTS, spooled=False) as fill:
            value = self.fn(*args, **kwargs)
        files = frozenset(close(fill.files))
        self.entries[key] = ((args, kwargs), value, files)
        saw(files, once=True)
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
    the files its fill ran are kept with the entry and handed to the running record on every hit. The one memo of the bake: a bare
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
