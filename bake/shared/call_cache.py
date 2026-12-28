"""A bake call kept by what it reads (bake-speed, 2026-11-10): the coarse bodies, the side plan, the desolation. Each such call costs seconds.
kept() returns the kept result when nothing the call reads changed, else calls it and keeps the result.

The key: the call's arguments (`args`, canonical JSON) and the checkout. An entry holds the code its making ran (bake/shared/code_ran.py: {file
name: sum}, checked on a hit, which hands it to the records running; an entry without one is made again), and
the bytes of every file the call read (opened through builtins.open, or read in a worker, at an import or from a memo via code_ran.span()).
An entry holds the bytes of each file the call writes (`outputs`) and its return
value; a hit writes the same bytes, so the bake's output is byte for byte the call's. A file goes by its role where the caller hands one
(kept()'s `roots`, _names()), else by its path: an entry made in one release's scratch folder hits in the next (PERF.79). Kept under store_paths.cache("bake-calls/<label>")
(MUME_CACHE moves it; MUME_BAKE_CALL_CACHE=off calls every time), the newest KEEP entries of each label."""
from __future__ import annotations

import builtins
import contextlib
import glob
import hashlib
import json
import os
import pickle
import sys

from bake.shared import code_ran
from bake.shared.data_sums import SYSTEM, file_sha, holds, list_sha, read_sha  # noqa: F401
from bake.shared.common import env, log

VERSION = b"call-cache 5"
KEEP = 4


def enabled():
    """Only a recorded release step or a tools entry may use persistent whole-result caches."""
    main = code_ran.entry_file()
    if main + code_ran.UNKNOWN in code_ran.IMPORT_DATA.get(main, ()):
        return False
    return env("MUME_BAKE_CALL_CACHE", "on") != "off" and (
        any(run.boundary or run.release for run in code_ran.receivers()) or main.startswith(code_ran.TOOLS))


def cache_dir(label):
    if not enabled():
        return None
    from bake.shared import paths as store_paths
    return store_paths.cache(os.path.join("bake-calls", label))


CHECKOUT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def _base_key(args):
    """The key before the files: the arguments and the checkout. The checkout is in it because a call also reads files of its own
    checkout that are not named (data/world/bake.json, the vocabularies): an entry made in another worktree records ITS copies, unchanged
    there, and would hit for this one whatever this one's hold (the class of pkg-1112a's stale edges, 2026-11-11)."""
    digest = hashlib.sha256(VERSION)
    digest.update(os.path.realpath(CHECKOUT).encode() + b"\0")
    digest.update(json.dumps(args, sort_keys=True, default=str).encode())
    return digest.hexdigest()


class _Record:
    """The files opened for reading and folders listed while recording."""

    def __enter__(self):
        self.files, self._open, self._listdir, self._scandir = {}, builtins.open, os.listdir, os.scandir

        def opened(file, mode="r", *rest, **kwargs):
            caller = sys._getframe(1)
            if (not code_ran._MAKING and isinstance(file, (str, bytes, os.PathLike))
                    and not any(c in str(mode) for c in "wax+") and code_ran.whose(caller) != code_ran.MACHINERY
                    and not (code_ran._import_running() and code_ran._importing(caller) is not None)):
                path = os.path.abspath(os.fsdecode(file))
                if not path.startswith(SYSTEM):
                    code_ran._merge_data(self.files, code_ran._read_data(path))
            return self._open(file, mode, *rest, **kwargs)

        def record_dir(path, caller):
            if (not code_ran._MAKING and isinstance(path, (str, bytes, os.PathLike))
                    and code_ran.whose(caller) != code_ran.MACHINERY
                    and not (code_ran._import_running() and code_ran._importing(caller) is not None)):
                target = os.path.abspath(os.fsdecode(path))
                if not target.startswith(SYSTEM):
                    code_ran._merge_data(self.files, {target: list_sha(target)})

        def listed(path="."):
            record_dir(path, sys._getframe(1))
            return self._listdir(path)

        def scanned(path="."):
            record_dir(path, sys._getframe(1))
            return self._scandir(path)

        builtins.open = opened
        os.listdir = listed
        os.scandir = scanned
        return self

    def __exit__(self, *exc):
        builtins.open = self._open
        os.listdir = self._listdir
        os.scandir = self._scandir


def _names(roots):
    """(name_of, path_of) of a call's files: a file under or beside a root (`roots`: {role: path}) by its role, as bake/shared/reads.py names a
    run's handed files, so that the release's scratch folder, a new path each release, is no part of a key; the rest by its path. A
    path two roles share goes by the first of them in `roots`' order."""
    from bake.shared import paths, reads
    held = {}
    for role, path in (roots or {}).items():
        if path:
            held.setdefault(os.path.abspath(path), role)
    by_role = {role: os.path.abspath(path) for role, path in (roots or {}).items() if path}
    name_of = reads._namer(held, os.path.abspath(paths.scratch(create=False)))
    return name_of, lambda name: reads._path_of(name, by_role)


@contextlib.contextmanager
def _machinery():
    code_ran._MAKING.append(True)
    try:
        yield
    finally:
        code_ran._MAKING.pop()


def _describe_change(path, sha):
    if sha.startswith("list:"):
        now = list_sha(path)
        return "%s (listing %s)" % (path, "missing" if now == "missing" else "changed")
    now = file_sha(path, viewed=sha.startswith("read:"))
    if now == "missing":
        return "%s (missing)" % path
    if sha == code_ran.CHANGED:
        return "%s (changed between reads)" % path
    return "%s (changed)" % path


def kept(label, args, outputs, call, roots=None):
    """call()'s return value, its files `outputs` written, from the cache when an entry of `label` for these `args` has every file it
    read still reading the same and every file of the code its making ran with its sum; else call() runs and is kept. `roots` ({role: path}): the call's handed files and folders, which name
    every file it reads (_names()), so an entry made in one release's scratch folder hits in the next."""
    folder = cache_dir(label)
    if folder is None:
        return call()
    base = _base_key(args)
    name_of, path_of = _names(roots)
    with _machinery():
        candidates = sorted(glob.glob(os.path.join(folder, base + "-*.pkl")), key=os.path.getmtime, reverse=True)
    for path in candidates:
        with _machinery():
            try:
                with open(path, "rb") as handle:
                    entry = pickle.load(handle)
            except (OSError, pickle.UnpicklingError, EOFError):
                continue
        if all((p := path_of(n)) is not None and holds(p, sha) for n, sha in entry["files"]) and code_ran.hit(entry.get("code")):
            code_ran._handed({path_of(n): sha for n, sha in entry["files"]})
            with _machinery():
                for out, data in zip(outputs, entry["outputs"]):
                    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
                    with open(out, "wb") as handle:
                        handle.write(data)
                os.utime(path)
            log("  %s: read back from the call cache (%s)" % (label, base[:12]))
            return entry["value"]
    with _Record() as record, code_ran.span("call " + label) as ran:
        value = call()
    written = {os.path.abspath(p) for p in outputs}
    inputs = dict(record.files)
    code_ran._merge_data(inputs, ran.data_sums())
    if set(inputs) & written:
        log("  %s: not kept (the call rewrites a file it reads)" % label)
        return value
    changed = [_describe_change(p, sha) for p, sha in sorted(inputs.items()) if not holds(p, sha)]
    if changed:
        shown = ", ".join(changed[:4]) + (" (+%d more)" % (len(changed) - 4) if len(changed) > 4 else "")
        log("  %s: not kept (data changed while it ran: %s)" % (label, shown))
        return value
    files = sorted((name_of(p), sha) for p, sha in inputs.items())
    with _machinery():
        data = []
        for out in outputs:
            with open(out, "rb") as handle:
                data.append(handle.read())
        path = os.path.join(folder, "%s-%s.pkl" % (base, hashlib.sha256(json.dumps(files).encode()).hexdigest()[:16]))
        try:
            partial = "%s.%d.part" % (path, os.getpid())
            with open(partial, "wb") as handle:
                pickle.dump({"files": files, "outputs": data, "value": value, "code": ran.code()}, handle, protocol=pickle.HIGHEST_PROTOCOL)
            os.replace(partial, path)
            for old in sorted(glob.glob(os.path.join(folder, "*.pkl")), key=os.path.getmtime, reverse=True)[KEEP:]:
                os.remove(old)
        except OSError as error:
            log("  ! the call cache (%s) was not written: %s" % (label, error))
    return value


MISS = object()


def recorded(call):
    """A task's value, data dependencies and recorded code for TaskStore.save(), including import and memo inputs that it did not reopen."""
    with _Record() as record, code_ran.span("task") as ran:
        value = call()
    code = ran.code()
    files = dict(record.files)
    code_ran._merge_data(files, ran.data_sums())
    code_ran.settle()
    return value, sorted(files.items()), code


def in_checkout(path):
    """`path` by its path in CHECKOUT when it lies under it, else absolute: how TaskStore names a file, so an entry reads alike in every worktree."""
    path = os.path.abspath(path)
    return os.path.relpath(path, CHECKOUT) if path.startswith(CHECKOUT + os.sep) else path


def from_checkout(name):
    """The file in_checkout() named, in this CHECKOUT."""
    return name if os.path.isabs(name) else os.path.join(CHECKOUT, name)


class TaskStore:
    """The results of a step's tasks kept by what they read (bake-speed 2026-12-03: the cave shell's storeys, bake/cave_shell/step.py). A task is a
    pure function of its arguments, handed over as bytes (a pickle: exact); the key holds the Python, numpy and pickle versions, the files `named` (what
    the code reads when it is imported: no task can record those) by their path in the checkout and their bytes, the task's name and its arguments. An
    entry also holds the files the task opened while it ran, a file of the checkout by its path in it (in_checkout()), and the code the step had run
    (recorded()), and hits only while each file, in the checkout that asks, still reads the same and each code file has its sum (code_ran.hit(): an
    entry without a code set is made again). So a hit is the value the task would return, in whichever worktree it was made: nothing is assumed
    untouched, and no folder is part of a key (FIX.1003).
    Under store_paths.cache("bake-tasks/<label>"); MUME_BAKE_CALL_CACHE=off: no store (open() returns None). prune() keeps the entries a run used
    and, of the others, the newest within KEEP_BYTES, and no file a killed process left half written."""
    KEEP_BYTES = 1 << 30

    @classmethod
    def open(cls, label, named=()):
        if not enabled():
            return None
        from bake.shared import paths as store_paths
        return cls(store_paths.cache(os.path.join("bake-tasks", label)), named)

    def __init__(self, folder, named=()):
        import sys
        import numpy
        os.makedirs(folder, exist_ok=True)
        self.folder, self.used = folder, set()
        digest = hashlib.sha256(VERSION + b"tasks 3\0")
        digest.update(("%s %s %s" % (sys.version, numpy.__version__, pickle.format_version)).encode())
        for path in named:
            digest.update(b"\0" + in_checkout(path).encode() + b"\0" + file_sha(path).encode())
        self.base = digest.digest()

    def key(self, name, chunks):
        """The key of task `name` on its arguments `chunks` (bytes each; a length before each, so no two lists of chunks read alike)."""
        digest = hashlib.sha256(self.base)
        digest.update(name.encode())
        for chunk in chunks:
            digest.update(b"\0%d\0" % len(chunk))
            digest.update(chunk)
        return digest.hexdigest()

    def path(self, key):
        return os.path.join(self.folder, key + ".pkl")

    def load(self, key):
        """The value kept under `key`, or MISS: no entry, an unreadable one, or a file the task read reads otherwise now."""
        path = self.path(key)
        with _machinery():
            try:
                with open(path, "rb") as handle:
                    entry = pickle.load(handle)
            except (OSError, pickle.UnpicklingError, EOFError, AttributeError, ValueError):
                return MISS
        files = {from_checkout(name): sha for name, sha in entry["files"]}
        if not all(holds(p, sha) for p, sha in files.items()) or not code_ran.hit(entry.get("code")):
            return MISS
        code_ran._handed(files)
        self.used.add(key)
        return entry["value"]

    def save(self, key, value, files, code=None):
        files = list(files)
        if not enabled() or not all(holds(p, sha) for p, sha in files):
            return
        path = self.path(key)
        with _machinery():
            try:
                partial = "%s.%d.part" % (path, os.getpid())
                with open(partial, "wb") as handle:
                    pickle.dump({"files": [(in_checkout(p), sha) for p, sha in files], "value": value, "code": code}, handle, protocol=pickle.HIGHEST_PROTOCOL)
                os.replace(partial, path)
                self.used.add(key)
            except OSError as error:
                log("  ! the task store (%s) was not written: %s" % (self.folder, error))

    def prune(self, keep_bytes=None):
        """Remove the entries this run did not use beyond `keep_bytes` (KEEP_BYTES) of them, the oldest first, and the half-written files of the
        processes that are gone (_sweep_partials()); returns how many files went."""
        with _machinery():
            room, removed = self.KEEP_BYTES if keep_bytes is None else keep_bytes, self._sweep_partials()
            rows = []
            for path in glob.glob(os.path.join(self.folder, "*.pkl")):
                try:
                    rows.append((os.path.getmtime(path), os.path.getsize(path), path))
                except OSError:
                    pass
            for _mtime, size, path in sorted(rows, reverse=True):
                used = os.path.basename(path)[:-len(".pkl")] in self.used
                room -= size
                if room < 0 and not used:
                    try:
                        os.remove(path)
                        removed += 1
                    except OSError:
                        pass
            return removed

    def _sweep_partials(self):
        """Remove each `<entry>.<process>.part` (save()) whose process runs no more, killed while it wrote; returns how many."""
        from bake.shared import paths
        with _machinery():
            removed = 0
            for path in glob.glob(os.path.join(self.folder, "*.part")):
                pid = path.split(".")[-2]
                if not pid.isdigit() or paths._start_time(int(pid)) is not None:
                    continue
                try:
                    os.remove(path)
                    removed += 1
                except OSError:
                    pass
            return removed


def roots(*, map_path=None, edges_path=None, overlays_dir=None, out_dir=None):
    """The roles of a plan's handed files and folders (kept()'s `roots`)."""
    return {"map": map_path, "edges": edges_path, "overlays": overlays_dir, "out": out_dir}
