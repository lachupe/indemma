"""What a computation read: every file it opened, stat'ed or listed while recording, with what each held then.

A memo whose key is what its computation really read cannot miss an input. recording() traces the opens (the audit hook), stats and
listings of this process and of the processes it forks while recording; touch() names a file a loader hands from memory. fingerprint()
gives the reads with their digests, each by the name of the handed path it is, lies under or lies above, unchanged() says whether every
one still holds the same.

A computation also uses files it does not open: one read when a module was imported, one that a memo or another kept result hands it from
memory. The code record of its making knows them (code_ran.Run.handed_data()) and hold() adds them to the recording:
bake/shared/surface_resume.py making() does both and is the one way to record the making of a kept result. A result that is read back hands
the files of its making on (hand_on()), as if it had been made here.

A file rewritten after it was read
fingerprints as REWRITTEN, which nothing equals: a result made from a file this run replaced is never taken as current. A file the run made
is its own, not an input, neither read nor REWRITTEN: one whose first access is a write, and one absent at the recording's first look and
there at a later look or at the end (a child process wrote it). A file there at the first look that changed stays REWRITTEN. A read made by the runner (bake/folders.json `runner`,
code_ran.runner_files(): the code that runs, records or stores a step, ADR 0324) is the machinery's, not the computation's: the nearest frame of
the read that is neither a library's nor this module's says whose it is (code_ran.whose(), the one rule, which the import data recorder keys
by too). A runner function that reads for its caller says so: code_ran.for_caller() (its reads are its caller's, the next frame out decides)
or touch() (it names the path). tests/test_runner_reads.py holds every file access of the
runner to one of the two or to the machinery, by name.
"""
from __future__ import annotations

import atexit
import contextlib
import hashlib
import os
import sys
import tempfile

from bake.shared import code_ran, common, paths, write_claims
from bake.shared.data_sums import SYSTEM, parted

CODE_SPOOL_SUFFIX = ".code-ran"
IGNORED_SUFFIXES = (".py", ".pyc", ".pyi", ".so", CODE_SPOOL_SUFFIX)
REWRITTEN = "rewritten during the run"

_ACTIVE = []
_HOOKED = []
_REAL_STAT = os.stat
_SHA = {}


class Recording:
    """The reads of one recording. A worker forked while it runs inherits it: the worker appends each read it makes (the code, the
    system, the memos and the scratch folder left out, as fingerprint() leaves them) to the recording's spool, one write a line, and the
    parent takes them in when it reads `reads`, so what a forked worker read counts as the parent's. A worker forked while the recording
    ran still spools after it stops; the spool goes when the process that made it ends."""

    def __init__(self):
        self._reads = {}
        self.owner = os.getpid()
        self.spool = None
        self._taken = 0
        self._spooled = set()
        self.created = set()
        self._seen = set()
        self._absent = set()
        self.data = {}

    def hold(self, data):
        """The data files the code record of the same making holds ({path: sum at the reading}, code_ran.Run.handed_data()) join the reads; a
        file the making wrote first is its own."""
        self._take_spool()
        for path, sha in data.items():
            if path not in self.created:
                self.data[path] = sha if self.data.get(path, sha) == sha else code_ran.CHANGED

    def wrote(self, path):
        """A write of `path`: a file whose first access in this recording is a write, or that was absent at its first look, is the run's own
        output, and a read of it is no input."""
        path = os.path.abspath(os.fsdecode(path))
        if path in self._absent:
            self._made(path)
        elif path not in self._seen:
            self.created.add(path)
            self._seen.add(path)

    def _made(self, path):
        self.created.add(path)
        self._absent.discard(path)
        for kind in ("f", "s", "l", "v"):
            self._reads.pop((kind, path), None)

    def _look(self, path, stamp):
        if path not in self._seen:
            self._seen.add(path)
            if stamp is None:
                self._absent.add(path)
            return False
        if path in self._absent and stamp is not None:
            self._made(path)
            return True
        return False

    @property
    def reads(self):
        self._take_spool()
        for path in [p for p in self._absent if _stamp(p) is not None]:
            self._made(path)
        return self._reads

    def add(self, kind, path):
        path = os.path.abspath(os.fsdecode(path))
        if path in self.created:
            return
        if (kind, path) in self._reads:
            if path in self._absent:
                self._look(path, _stamp(path))
            return
        stamp = _stamp(path)
        if self._look(path, stamp):
            return
        self._reads[(kind, path)] = stamp
        if os.getpid() != self.owner and self.spool is not None and (kind, path) not in self._spooled:
            self._spooled.add((kind, path))
            if not _left_in_child(kind, path):
                _append(self.spool, "%s\t%s\t%s\n" % (kind, "" if stamp is None else "%d,%d,%d" % stamp, path))

    def adopt(self, rows, created):
        """A child process's record merged in: `created`, the files it wrote first (a read of one this recording made after the child wrote
        it is no input), and `rows` [(kind, path, stamp)], its reads, less the files this recording wrote for it."""
        self._take_spool()
        for path in created:
            path = os.path.abspath(path)
            for kind in ("f", "s"):
                if (kind, path) in self._reads and self._reads[(kind, path)] == _stamp(path):
                    del self._reads[(kind, path)]
            self.created.add(path)
        for kind, path, stamp in rows:
            path = os.path.abspath(path)
            if path not in self.created:
                self._reads.setdefault((kind, path), stamp)

    def merge(self, other):
        """The Recording `other` as it stands joins this one: its reads, the files it wrote first and the data it holds."""
        self._take_spool()
        for key, stamp in other.reads.items():
            self._reads.setdefault(key, stamp)
        self.created |= other.created
        self.hold(other.data)

    def rows(self, leave=()):
        """The (kind, path) of every file the recording names, sorted: opened, looked at or held (hold()), without what ignored() names, the paths
        under `leave` (inputs keyed by value) with their parts, and the bytes and stat of a file read as the found layer's view (kind "v", which stands for them)."""
        held = machinery()
        rows = {*self.reads, *((_data_kind(path, sha), path) for path, sha in self.data.items())}
        viewed = {path for kind, path in rows if kind == "v"}
        return sorted((kind, path) for kind, path in rows
                      if not (ignored(path, kind, held) or _under(_file_of(kind, path), leave) or (kind in ("f", "s") and path in viewed)))

    def moved(self, kind, path, now):
        """Whether the file changed since it was read: `now` (digest()) is not what it summed to at the reading, or an opened one has another stamp."""
        held = self.data.get(path) if kind in ("f", "v", "l") else None
        if held is not None and _data_kind(path, held) == kind and now != ("none" if held == "missing" else held):
            return True
        return kind == "f" and (kind, path) in self._reads and self._reads[(kind, path)] != _stamp(path)

    def fingerprint(self, names=None, leave=()):
        """[[kind, name, digest]] of rows(), sorted; a file that moved since it was read is REWRITTEN. `names` ({path: name}): a path the run was
        handed goes by its name, a path under a handed folder by `name/rest`, a folder above a handed path by `name/..`, and a file of the scratch
        folder beside or below such a folder (a handed file's twin) by `name/../rest`: where the run was handed its files is no part of what it
        read."""
        name_of = _namer({os.path.abspath(p): n for p, n in (names or {}).items()}, os.path.abspath(paths.scratch(create=False)))
        out = []
        for kind, path in self.rows([os.path.abspath(p) for p in leave]):
            now = _sees(kind, path, self.data.get(path))
            out.append([kind, name_of(path), REWRITTEN if self.moved(kind, path, now) else now])
        return sorted(out)

    def open_spool(self):
        if self.spool is None and os.getpid() == self.owner:
            handle, self.spool = tempfile.mkstemp(prefix="reads-", suffix=".spool", dir=paths.scratch())
            os.close(handle)
            _SPOOLS.append((self.owner, self.spool))

    def _take_spool(self):
        if self.spool is None or os.getpid() != self.owner or not os.path.exists(self.spool):
            return
        with open(self.spool, "rb") as handle:
            handle.seek(self._taken)
            data = handle.read()
        end = data.rfind(b"\n") + 1
        self._taken += end
        for line in data[:end].decode().splitlines():
            kind, stamp, path = line.split("\t", 2)
            held = tuple(int(n) for n in stamp.split(",")) if stamp else None
            if path in self.created or self._look(path, held):
                continue
            self._reads.setdefault((kind, path), held)


_SPOOLS = []
_CHILD_LEFT = []


def _append(path, line):
    handle = os.open(path, os.O_WRONLY | os.O_APPEND)
    try:
        os.write(handle, line.encode())
    finally:
        os.close(handle)


def _left_in_child(kind, path):
    held, scratch = _CHILD_LEFT[0]
    return ignored(path, kind, held) or _under(path, (scratch,))


def _before_fork():
    """In the parent, before a fork while recording: each recording's spool, and the folders a worker leaves out (machinery(), the
    scratch folder), worked out here so that a worker's audit hook only compares paths: it never imports, opens or runs a process."""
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


def _stamp(path):
    part = parted(path)
    try:
        st = _REAL_STAT(part[0] if part else path)
    except OSError:
        return None
    return (st.st_size, st.st_mtime_ns, st.st_ino)


def machinery():
    """The paths whose files are no input of what reads them: the keyed caches (bake/shared/paths.py cache()), the piece store (bake_store(),
    with its journal files), the runs' snapshots (bake_runs()) and the steps' Godot hand-over homes (handover_root()). Each holds results keyed by
    their own inputs or a run's own record; a lookup's listing or a read of an entry is the machinery, and a folder a run makes for
    itself would else move every result whose run looked."""
    store = os.path.abspath(paths.bake_store())
    return (os.path.abspath(paths.cache(create=False)), store, store + "-wal", store + "-shm",
            os.path.abspath(paths.bake_runs()), os.path.abspath(paths.handover_root()))


def _imports_from(path):
    if path in sys.path or os.path.isfile(os.path.join(path, "__init__.py")):
        return True
    return any(path in list(getattr(module, "__path__", None) or ()) for module in list(sys.modules.values()))


def _file_of(kind, path):
    """The file a read of `path` is of: of a part of a table file (bake/shared/keyed_table.py) that file, whatever its last field is called."""
    return (parted(path) or (path,))[0] if kind == "v" else path


def ignored(path, kind="f", held=None):
    """Whether a read of `path` is none of the run's inputs: code, the system, the interpreter's own files, the keyed caches and the
    store (machinery(); `held` when the caller made it once), and the import system's listing of a folder it imports from."""
    path = _file_of(kind, path)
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


_SELF = os.path.realpath(__file__)


def _read(kind, path):
    """A read by the code running now, unless the runner made it (code_ran.whose(), this module's frames nobody's)."""
    if code_ran.whose(sys._getframe(1), _SELF) != code_ran.MACHINERY:
        _add(kind, path)


def _wrote(path):
    write_claims.wrote(path)
    for rec in _ACTIVE:
        rec.wrote(path)


def touch(path, kind="f"):
    """A read of `path` named by the code that makes it for its caller (a loader's cache serving it from memory, a runner function handed the
    path): every recording running now holds it, whoever's frame names it. `kind`: "f" its bytes, "l" a folder's names, "s" whether it is there,
    "v" the found layer's view of it (viewed()): its sum_of(), which stands for the file's bytes and stat, or a part of a keyed table
    (bake/shared/keyed_table.py `<file>#<selector>`)."""
    if _ACTIVE:
        _add(kind, path)


def viewed(path):
    """A read of the found layer at `path` as its view (bake/shared/found_layer.py load()), or of a part of a keyed table
    (bake/shared/keyed_table.py): kind "v", whose by the frames as an open's is."""
    if _ACTIVE:
        _read("v", path)


def _audit(event, args):
    if not _ACTIVE:
        return
    if event == "open":
        path, mode, flags = args
        if path is None or isinstance(path, int):
            return
        if mode is not None:
            if any(c in str(mode) for c in "wax+"):
                _wrote(path)
                return
        elif flags is not None and flags & (os.O_WRONLY | os.O_RDWR | os.O_CREAT):
            _wrote(path)
            return
        _read("f", path)
    elif event in write_claims.PATHS:
        write_claims.moved(event, args)
        if event == "os.rename" and args[1] is not None and not isinstance(args[1], int):
            _wrote(args[1])
    elif event in ("os.listdir", "os.scandir"):
        path = args[0] if args else "."
        if path is None or isinstance(path, int):
            path = "."
        _read("l", path)


def _stat(path, *a, **k):
    if _ACTIVE and not isinstance(path, int) and k.get("dir_fd") is None:
        _read("s", path)
    return _REAL_STAT(path, *a, **k)


def unhanded(rec, data):
    """The (kind, path) reads of `rec` that `data` ({path: sum}, a code record's) does not name: files looked for and not found, folders
    listed, files only stat'ed. A memo keeps them of its fill and touches them at every hit; rows() drops those that are no input."""
    return tuple((kind, path) for (kind, path), stamp in rec.reads.items()
                 if (kind in ("s", "l") or stamp is None or path not in data)
                 and not (path.endswith(IGNORED_SUFFIXES) or "__pycache__" in path or path.startswith(SYSTEM)))


def start():
    """A Recording of every read from now until stop() (nested recordings each hold the inner reads too)."""
    if not _HOOKED:
        code_ran.runner_files()
        sys.addaudithook(_audit)
        _HOOKED.append(True)
    rec = Recording()
    _ACTIVE.append(rec)
    os.stat = _stat
    return rec


_PROCESS = []


def start_process():
    """The process's own recording, from this call on (bake/shared/step_record.py, bake/world_bake.py). A file read at an import before it is
    not in it: the code record of a making knows that one (bake/shared/code_ran.py handed_data()). One a process: a second call returns the
    one running."""
    if _PROCESS and _PROCESS[0] in _ACTIVE:
        return _PROCESS[0]
    rec = start()
    _PROCESS[:] = [rec]
    return rec


def process():
    """The process's own recording (start_process()), or None."""
    return _PROCESS[0] if _PROCESS else None


def merged(*recordings):
    """The Recording of what every one of `recordings` holds now (None skipped)."""
    out = Recording()
    for rec in recordings:
        if rec is not None:
            out.merge(rec)
    return out


def data_fingerprint(*recordings):
    """making_fingerprint() of `recordings` and the process's own recording: for a result whose key does not hold every value it was handed."""
    return making_fingerprint(process(), *recordings)


def making_fingerprint(*recordings):
    """The fingerprint of the files `recordings` read (Recording objects, None skipped), without the scratch folder (a run's handed files,
    keyed by value where they are read) and without what ignored() names. A path of the checkout or a fixed folder goes by its path; in a
    bake step a path of the step's own folder goes by STEP (step_names()), so a later step checks its own in/ and out/, and the folders above
    the step's are left out."""
    rows = merged(*recordings).fingerprint(names=step_names(), leave=[paths.scratch(create=False)])
    return [row for row in rows if row[1] != STEP + "/.." and not row[1].startswith(STEP + "/../")]


STEP = "step"


def step_names():
    """{a bake step's folder: STEP} while the process runs as a step (BAKE_STEP_SCRATCH, its tmp/), else {}: a kept fingerprint names the
    step's in/ and out/ as STEP/in and STEP/out, and a later step that reads it back checks them in its own folder, never in the step's
    that made it."""
    scratch = common.env("BAKE_STEP_SCRATCH")
    if not scratch:
        return {}
    return {os.path.dirname(os.path.abspath(scratch)): STEP, os.path.dirname(os.path.realpath(scratch)): STEP}


WORLD = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "world")


def foreign(name):
    """Whether a kept read's `name` is a path this bake step may not read: a folder of another step or of another run's work folder (under the
    work folder holding this step's, or the machine's scratch folder) or a release output of data/world (manifest.OUTPUTS, the same
    rule as bake/step_folders.py's check). A state kept by a run outside the steps names those, and a step does not take it."""
    if not os.path.isabs(name) or not step_names() or _under(name, tuple(step_names())):
        return False
    from bake.shared import manifest
    if _under(name, (WORLD,)):
        return os.path.relpath(name, WORLD).replace(os.sep, "/") in manifest.OUTPUTS
    roots = [os.path.dirname(folder) for folder in step_names()] + [os.path.abspath(paths.machine_scratch())]
    return _under(name, roots)


def stop(rec):
    if rec in _ACTIVE:
        _ACTIVE.remove(rec)
    if not _ACTIVE:
        os.stat = _REAL_STAT


@contextlib.contextmanager
def recording():
    rec = start()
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
    """What a read sees now: a file's sha256, a path's kind and size, a folder's names; for kind "v" the found layer's view sum, a keyed table
    part's sum or the sum of a folder handed whole; "none" where nothing is."""
    if kind == "v":
        if parted(path) or os.path.isdir(path):
            from bake.shared.data_sums import file_sha as data_sha
            now = data_sha(path)
            return "none" if now == "missing" else now
        if not os.path.isfile(path):
            return "none"
        from bake.shared import found_layer
        return found_layer.sum_of(path)
    if kind == "f":
        if not os.path.isfile(path):
            return "none"
        return file_sha(path)
    if kind == "s":
        stamp = _stamp(path)
        if stamp is None:
            return "none"
        return "dir" if os.path.isdir(path) else "file %d" % stamp[0]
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


def _data_kind(path, sha):
    if sha.startswith("list:"):
        return "l"
    return "v" if parted(path) or sha.startswith(("read:", "folder:")) else "f"


def _sees(kind, path, seen):
    """What the read sees now, in the form of `seen`: a listing that data handed on is held by data_sums.list_sha(), any other read by digest()."""
    if kind == "l" and (seen or "").startswith("list:"):
        from bake.shared.data_sums import list_sha
        return list_sha(path)
    return digest(kind, path)


def hand_on(fingerprint_, paths=None):
    """A kept result that named `fingerprint_` is read back (unchanged() has said yes, for the same `paths`): the files of its making join the
    recordings (touch()) and the code records (code_ran) that run, so that a result made with this one inside it names them too."""
    paths = dict({name: path for path, name in step_names().items()}, **(paths or {}))
    data = {}
    for kind, name, seen in fingerprint_:
        path = os.path.abspath(_path_of(name, paths))
        touch(path, kind)
        if kind in ("f", "v") or seen.startswith("list:"):
            data[path] = "missing" if seen == "none" else seen
    code_ran._handed(data)


def unchanged(fingerprint_, paths=None):
    """Whether every read of a fingerprint sees what it saw; `paths` ({name: path}) resolves the reads fingerprint() named."""
    paths = dict({name: path for path, name in step_names().items()}, **(paths or {}))
    for kind, name, seen in fingerprint_:
        if foreign(name):
            return False
        path = _path_of(name, paths)
        if seen == REWRITTEN or path is None or _sees(kind, os.path.abspath(path), seen) != seen:
            return False
    return True
