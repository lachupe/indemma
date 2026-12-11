"""What a computation read: every file it opened, stat'ed or listed while recording, with what each held then.

A memo whose key is what its computation really read cannot miss an input. recording() traces the opens (the audit hook), stats and
listings of this process and of the processes it forks while recording; touch() names a file a loader hands from memory. fingerprint()
gives the reads with their digests, each by the name of the handed path it is, lies under or lies above, unchanged() says whether every
one still holds the same. A file rewritten after it was read
fingerprints as REWRITTEN, which nothing equals: a result made from a file this run replaced is never taken as current.
"""
from __future__ import annotations

import atexit
import contextlib
import hashlib
import os
import stat
import sys
import tempfile

from bake.shared import paths, worker_report

CODE_SPOOL_SUFFIX = ".code-ran"
IGNORED_SUFFIXES = (".py", ".pyc", ".pyi", ".so", CODE_SPOOL_SUFFIX)
SYSTEM = ("/proc/", "/sys/", "/dev/")
REWRITTEN = "rewritten during the run"

_ACTIVE = []
_HOOKED = []
_REAL_STAT = os.stat
_SHA = {}


class Recording:
    """The reads of one recording. A worker forked while it runs inherits it: the worker appends each read it makes (the code, the
    system and the memos left out) to the recording's spool in one framed write, and the
    parent takes them in when it reads `reads`, so what a forked worker read counts as the parent's. A worker forked while the recording
    ran still spools after it stops; the spool goes when the process that made it ends."""

    def __init__(self, *, strict=False):
        self.strict = strict
        self._reads = {}
        self.owner = os.getpid()
        self.spool = None
        self._taken = 0
        self.report_failed = False
        self.conflicts = set()
        self.created = set()

    def wrote(self, path):
        """A write of `path`: a file whose first access in this recording is a write is the run's own output, and a later read of it is no input."""
        path = os.path.abspath(os.fsdecode(path))
        if all((kind, path) not in self._reads for kind in ("f", "d", "s")):
            self.created.add(path)

    @property
    def reads(self):
        self._take_spool()
        return self._reads

    def add(self, kind, path):
        path = os.path.abspath(os.fsdecode(path))
        if (kind, path) in self._reads or path in self.created:
            return
        stamp = _stamp(path, kind)
        self._reads[(kind, path)] = stamp
        if os.getpid() != self.owner and self.spool is not None and not _left_in_child(kind, path, self.strict):
            if not worker_report.append(self.spool, [kind, path, stamp]):
                self.report_failed = True

    def adopt(self, rows, created):
        """A child process's record merged in: `created`, the files it wrote first (a read of one this recording made after the child wrote
        it is no input), and `rows` [(kind, path, stamp)], its reads, less the files this recording wrote for it."""
        self._take_spool()
        for path in created:
            path = os.path.abspath(path)
            for kind in ("f", "d", "s"):
                if (kind, path) in self._reads and self._reads[(kind, path)] == _stamp(path, kind):
                    del self._reads[(kind, path)]
            self.created.add(path)
        for kind, path, stamp in rows:
            path = os.path.abspath(path)
            if path not in self.created:
                self.merge({(kind, path): stamp})

    def merge(self, other):
        self._take_spool()
        for key, stamp in other.items():
            if self._reads.setdefault(key, stamp) != stamp:
                self.conflicts.add(key)

    def inherit(self, other):
        self.merge(other.reads)
        self.conflicts.update(other.conflicts)
        self.report_failed |= other.report_failed

    def fingerprint(self, names=None, leave=()):
        return fingerprint(self.reads, names, leave, conflicts=self.conflicts, complete=not self.report_failed)

    def open_spool(self):
        if self.spool is None and os.getpid() == self.owner:
            handle, self.spool = tempfile.mkstemp(prefix="reads-", suffix=".spool", dir=paths.scratch())
            os.close(handle)
            _SPOOLS.append((self.owner, self.spool))

    def _take_spool(self):
        if self.spool is None or os.getpid() != self.owner or self.report_failed:
            return
        try:
            self._taken, rows = worker_report.take(self.spool, self._taken)
            for row in rows:
                if not (isinstance(row, list) and len(row) == 3 and row[0] in ("f", "d", "s", "l")
                        and isinstance(row[1], str) and os.path.isabs(row[1])
                        and (row[2] is None or isinstance(row[2], list)
                             and len(row[2]) in ((0, 1) if row[0] == "s" else (4,))
                             and all(type(value) is int for value in row[2]))):
                    raise ValueError("invalid reads report")
                kind, path, stamp = row
                stamp = tuple(stamp) if stamp is not None else None
                if self._reads.setdefault((kind, path), stamp) != stamp:
                    self.conflicts.add((kind, path))
        except (OSError, ValueError):
            self.report_failed = True


_SPOOLS = []
_CHILD_LEFT = []


def _left_in_child(kind, path, strict):
    held, scratch = _CHILD_LEFT[0]
    return ignored(path, kind, held) or (not strict and _under(path, (scratch,)))


def active_recordings():
    return tuple(_ACTIVE)


def worker_receipt():
    pid = os.getpid()
    inherited = [rec for rec in _ACTIVE if rec.owner != pid]
    if any(rec.report_failed or rec.spool is None for rec in inherited):
        return None
    return tuple(rec.spool for rec in inherited)


def _before_fork():
    """In the parent, before a fork while recording: each recording's spool, and the cache paths a worker leaves out (machinery()), worked out here so that a worker's audit hook only compares paths: it never imports, opens or runs a process."""
    if not _ACTIVE:
        return
    for rec in _ACTIVE:
        rec.open_spool()
    _CHILD_LEFT[:] = [(machinery(), os.path.abspath(paths.scratch(create=False)))]


def _remove_spools():
    for owner, path in _SPOOLS:
        if owner == os.getpid():
            try:
                os.remove(path)
            except OSError:
                pass


if hasattr(os, "register_at_fork"):
    os.register_at_fork(before=_before_fork)
atexit.register(_remove_spools)


def _stamp(path, kind="f"):
    try:
        st = _REAL_STAT(path)
    except OSError:
        return None
    if kind == "s":
        return () if stat.S_ISDIR(st.st_mode) else (st.st_size,)
    return (st.st_size, st.st_mtime_ns, st.st_ino, st.st_ctime_ns)


def machinery():
    """The paths whose files are no input of what reads them: the keyed caches (bake/shared/paths.py cache()), the piece store (bake_store(),
    with its journal files), the states kept beside it (bake_keep()) and the runs' snapshots (bake_runs()). Each holds results keyed by
    their own inputs or a run's own record; a lookup's listing or a read of an entry is the machinery, and a folder a run makes for
    itself would else move every result whose run looked."""
    store = os.path.abspath(paths.bake_store())
    return (os.path.abspath(paths.cache(create=False)), store, store + "-wal", store + "-shm", paths.bake_keep(),
            os.path.abspath(paths.bake_runs()))


def _imports_from(path):
    if path in sys.path or os.path.isfile(os.path.join(path, "__init__.py")):
        return True
    return any(path in list(getattr(module, "__path__", None) or ()) for module in list(sys.modules.values()))


def ignored(path, kind="f", held=None):
    """Whether a read of `path` is none of the run's inputs: code, the system, the interpreter's own files, the keyed caches and the
    store (machinery(); `held` when the caller made it once), and the import system's listing of a folder it imports from."""
    if kind == "d":
        return path.endswith(CODE_SPOOL_SUFFIX) or _under(path, machinery() if held is None else held)
    if path.endswith(IGNORED_SUFFIXES) or "__pycache__" in path or path.startswith(SYSTEM):
        return True
    if any(path.startswith(p + os.sep) for p in {sys.prefix, sys.base_prefix, sys.exec_prefix} if p):
        return True
    if _under(path, machinery() if held is None else held):
        return True
    return kind == "l" and _imports_from(path)


def _add(kind, path):
    for rec in _ACTIVE:
        rec.add(kind, path)


def output(path):
    """Declare a destination before the writer checks its metadata."""
    for rec in _ACTIVE:
        rec.wrote(path)


def touch(path):
    """A read of `path` served from memory (a loader's cache): every recording running now holds it."""
    if _ACTIVE:
        _add("f", path)


def _opened(path, code):
    path = os.path.abspath(os.fsdecode(path))
    caller = code.co_filename
    folder, source = os.path.split(os.path.abspath(caller))
    internal = (caller.startswith("<frozen importlib.")
                or (folder == os.path.dirname(os.path.abspath(__file__))
                    and (source in ("code_ran.py", "reads.py", "solve_runtime.py", "worker_report.py")
                         or source == "manifest.py" and code.co_name in ("_parse", "source_bytes"))))
    excluded = (path.endswith(IGNORED_SUFFIXES) or "__pycache__" in path
                or any(path.startswith(prefix + os.sep) for prefix in (sys.prefix, sys.base_prefix, sys.exec_prefix)))
    for rec in _ACTIVE:
        rec.add("d" if rec.strict and excluded and not internal else "f", path)


def _audit(event, args):
    if not _ACTIVE:
        return
    if event == "open":
        path, mode, flags = args
        if path is None or isinstance(path, int):
            return
        if mode is not None:
            if any(c in str(mode) for c in "wax+"):
                output(path)
                return
        elif flags is not None and flags & (os.O_WRONLY | os.O_RDWR | os.O_CREAT):
            output(path)
            return
        _opened(path, sys._getframe(1).f_code)
    elif event == "os.rename":
        if len(args) > 1 and args[1] is not None and not isinstance(args[1], int):
            output(args[1])
    elif event in ("os.listdir", "os.scandir"):
        path = args[0] if args else "."
        if path is None or isinstance(path, int):
            path = "."
        _add("l", path)


def _stat(path, *a, **k):
    if _ACTIVE and not isinstance(path, int) and k.get("dir_fd") is None:
        _add("s", path)
    return _REAL_STAT(path, *a, **k)


def start(*, strict=False):
    """A Recording of every read from now until stop() (nested recordings each hold the inner reads too)."""
    if not _HOOKED:
        sys.addaudithook(_audit)
        _HOOKED.append(True)
    rec = Recording(strict=strict)
    _ACTIVE.append(rec)
    os.stat = _stat
    return rec


_PROCESS = []


def start_process():
    """The process's own recording, from its first import on (bake/shared/step_record.py, tools/world_bake.py): what its imports read as well
    as its stages. One a process: a second call returns the one running."""
    if _PROCESS and _PROCESS[0] in _ACTIVE:
        return _PROCESS[0]
    rec = start()
    _PROCESS[:] = [rec]
    return rec


def process():
    """The process's own recording (start_process()), or None."""
    return _PROCESS[0] if _PROCESS else None


def data_fingerprint(*recordings, leave=None, names=None):
    """The fingerprint of the files the code read itself: the reads of `recordings` (Recording objects, None skipped) and of the
    process's own recording, without the scratch folder (a run's handed files, keyed by value where they are read) and without what
    ignored() names. Every path is the checkout's or a fixed folder's, so another process of the same bake checks it as it is."""
    merged = Recording()
    for rec in (process(),) + recordings:
        if rec is not None:
            merged.inherit(rec)
    return merged.fingerprint(names, leave=[paths.scratch(create=False)] if leave is None else leave)


def stop(rec):
    if rec in _ACTIVE:
        _ACTIVE.remove(rec)
    if not _ACTIVE:
        os.stat = _REAL_STAT


@contextlib.contextmanager
def recording(*, strict=False):
    rec = start(strict=strict)
    try:
        yield rec
    finally:
        stop(rec)


def file_sha(path):
    """The sha256 of a file's bytes, made once a process for one (size, mtime, inode)."""
    stamp = _stamp(path)
    if stamp is None:
        return "none"
    key = (path, stamp)
    if key not in _SHA:
        digest = hashlib.sha256()
        with open(path, "rb") as handle:
            for chunk in iter(lambda: handle.read(1 << 20), b""):
                digest.update(chunk)
        _SHA[key] = digest.hexdigest()
    return _SHA[key]


def digest(kind, path):
    """What a read sees now: a file's sha256, a path's kind and size, a folder's names; "none" where nothing is."""
    if kind in ("f", "d"):
        return file_sha(path) if os.path.isfile(path) else "none"
    if kind == "s":
        stamp = _stamp(path, kind)
        if stamp is None:
            return "none"
        return "file %d" % stamp[0] if stamp else "dir"
    try:
        return hashlib.sha256("\0".join(sorted(os.listdir(path))).encode()).hexdigest()
    except OSError:
        return "none"


def _under(path, roots):
    return any(path == r or path.startswith(r + os.sep) for r in roots)


def _parents(path):
    while True:
        parent = os.path.dirname(path)
        if parent == path:
            return
        yield parent
        path = parent


def _namer(names, scratch=None):
    above = {}
    for root, name in sorted(names.items()):
        for ups, parent in enumerate(_parents(root), 1):
            if parent not in names and (parent not in above or (ups, name) < above[parent]):
                above[parent] = (ups, name)

    def name_of(path):
        if path in names:
            return names[path]
        for parent in _parents(path):
            if parent in names:
                return names[parent] + "/" + os.path.relpath(path, parent).replace(os.sep, "/")
        if path in above:
            ups, name = above[path]
            return name + "/.." * ups
        if scratch and _under(path, (scratch,)):
            for parent in _parents(path):
                if parent in above:
                    ups, name = above[parent]
                    return name + "/.." * ups + "/" + os.path.relpath(path, parent).replace(os.sep, "/")
        return path
    return name_of


def _path_of(name, paths):
    if name in paths:
        return paths[name]
    root, slash, rest = name.partition("/")
    if slash and root in paths:
        return None if paths[root] is None else os.path.normpath(os.path.join(paths[root], rest))
    return name if os.path.isabs(name) else None


def fingerprint(reads, names=None, leave=(), *, conflicts=(), complete=True):
    """[[kind, name, digest]] of the reads ({(kind, path): stamp at the read}), sorted; what ignored() names and the paths under
    `leave` (inputs keyed by value) left out. `names` ({path: name}): a path the run was handed goes by its name, a path under a handed
    folder by `name/rest`, a folder above a handed path by `name/..`, and a file of the scratch folder beside or below such a folder (a
    handed file's twin) by `name/../rest`: where the run was handed its files is no part of what it read."""
    name_of = _namer({os.path.abspath(p): n for p, n in (names or {}).items()}, os.path.abspath(paths.scratch(create=False)))
    leave = [os.path.abspath(p) for p in leave]
    held = machinery()
    out = [] if complete else [["f", "incomplete worker reads", REWRITTEN]]
    for (kind, path), stamp in sorted(reads.items()):
        if ignored(path, kind, held) or _under(path, leave):
            continue
        now = digest(kind, path)
        if (kind, path) in conflicts or stamp != _stamp(path, kind):
            now = REWRITTEN
        out.append([kind, name_of(path), now])
    return sorted(out)


def valid_fingerprint(value):
    return isinstance(value, list) and all(
        isinstance(row, (list, tuple)) and len(row) == 3 and row[0] in ("f", "d", "s", "l")
        and isinstance(row[1], str) and bool(row[1]) and isinstance(row[2], str)
        for row in value
    )


def unchanged(fingerprint_, paths=None):
    """Whether every read of a fingerprint sees what it saw; `paths` ({name: path}) resolves the reads fingerprint() named."""
    paths = paths or {}
    for kind, name, seen in fingerprint_:
        path = _path_of(name, paths)
        if seen == REWRITTEN or path is None:
            return False
        path = os.path.abspath(path)
        if _ACTIVE:
            _add(kind, path)
        try:
            if digest(kind, path) != seen:
                return False
        except OSError:
            return False
    return True
