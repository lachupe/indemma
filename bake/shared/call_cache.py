"""A bake call kept by what it reads (bake-speed, 2026-11-10). A release makes some plans more than once with the same inputs: the side plan
(side_compose.extras) in stage 1's real pass and again in stage 2, whose notch moves no floor the plan reads; each such call costs seconds.
kept() returns the kept result when nothing the call reads changed, else calls it and keeps the result.

The key: the call's arguments (`args`, canonical JSON) and the checkout. An entry holds the code its making ran (bake/shared/code_ran.py: {file
name: sum}, checked on a hit, which hands it to the records running; an entry without one is made again), and
the bytes of every file the call opened for reading (recorded through builtins.open: gzip, json and ElementTree go through it), plus the files
`named` outright (a reader in C would escape the record). An entry holds the bytes of each file the call writes (`outputs`) and its return
value; a hit writes the same bytes, so the bake's output is byte for byte the call's. A file goes by its role where the caller hands one
(kept()'s `roots`, _names()), else by its path: an entry made in one release's scratch folder hits in the next (PERF.79). Kept under store_paths.cache("bake-calls/<label>")
(MUME_CACHE moves it; MUME_BAKE_CALL_CACHE=off calls every time), the newest KEEP entries of each label."""
from __future__ import annotations

import builtins
import glob
import hashlib
import json
import os
import pickle

from bake.shared import code_ran
from bake.shared.common import env, log

VERSION = b"call-cache 3"
KEEP = 4


def enabled():
    """Only a recorded release step or a tools entry may use persistent whole-result caches."""
    import sys
    main = getattr(sys.modules.get("__main__"), "__file__", "")
    if main and any(path.endswith(code_ran.UNKNOWN) for path in code_ran.IMPORT_DATA.get(os.path.realpath(main), ())):
        return False
    return env("MUME_BAKE_CALL_CACHE", "on") != "off" and (
        any(run.boundary or run.release for run in code_ran.receivers()) or bool(main) and os.path.realpath(main).startswith(code_ran.TOOLS))


def cache_dir(label):
    if not enabled():
        return None
    from bake.shared import paths as store_paths
    return store_paths.cache(os.path.join("bake-calls", label))


def file_sha(path, viewed=False):
    """The sum a call is keyed by for the file at `path`: the found layer's (bake/shared/found_layer.py sum_of(), its view of the data, ADR 0354)
    where `path` is the stack's found layer or the call read it as one (`viewed`), else the sha256 of its bytes; a folder (the map seed) by
    the names and sums of every file under it, so that a call keyed by the folder is keyed by its files even where it read them from a
    memo of this process and opened none; "missing" where there is none."""
    from bake.shared import found_layer
    if viewed or found_layer.is_found(path):
        return found_layer.sum_of(path) if os.path.isfile(path) else "missing"
    if os.path.isdir(path):
        rows = [(os.path.relpath(p, path).replace(os.sep, "/"), file_sha(p)) for p in files_under(path)]
        return "folder:" + hashlib.sha256(json.dumps(rows).encode()).hexdigest()
    digest = hashlib.sha256()
    try:
        with open(path, "rb") as handle:
            for block in iter(lambda: handle.read(1 << 20), b""):
                digest.update(block)
    except OSError:
        return "missing"
    return digest.hexdigest()


def holds(path, sha):
    """Whether the file at `path` still sums to `sha`, as file_sha() summed it: a view's sum ("read:") by the view."""
    return file_sha(path, viewed=sha.startswith("read:")) == sha


def read_sha(path):
    """file_sha() of a file a call opened: by the view where the call read it through the found layer's accessor."""
    from bake.shared import found_layer
    if path.endswith(code_ran.UNKNOWN):
        return code_ran.UNKNOWN
    return file_sha(path, viewed=os.path.abspath(path) in found_layer.VIEWED)


def files_under(folder):
    """Every file under `folder`, dotfiles too, sorted."""
    return sorted(os.path.join(base, name) for base, _dirs, names in os.walk(folder) for name in names if os.path.isfile(os.path.join(base, name)))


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
    """The files opened for reading while recording."""

    def __enter__(self):
        self.paths, self._open = set(), builtins.open

        def opened(file, mode="r", *rest, **kwargs):
            if isinstance(file, (str, bytes, os.PathLike)) and not any(c in str(mode) for c in "wax+"):
                self.paths.add(os.path.abspath(os.fsdecode(file)))
            return self._open(file, mode, *rest, **kwargs)
        builtins.open = opened
        return self

    def __exit__(self, *exc):
        builtins.open = self._open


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


def kept(label, args, named, outputs, call, roots=None):
    """call()'s return value, its files `outputs` written, from the cache when an entry of `label` for these `args` has every file it
    read still reading the same and every file of the code its making ran with its sum; else call() runs and is kept. `roots` ({role: path}): the call's handed files and folders, which name
    every file it reads (_names()), so an entry made in one release's scratch folder hits in the next."""
    folder = cache_dir(label)
    if folder is None:
        return call()
    base = _base_key(args)
    name_of, path_of = _names(roots)
    named_at = {name_of(os.path.abspath(p)): p for p in named}
    for path in sorted(glob.glob(os.path.join(folder, base + "-*.pkl")), key=os.path.getmtime, reverse=True):
        try:
            with open(path, "rb") as handle:
                entry = pickle.load(handle)
        except (OSError, pickle.UnpicklingError, EOFError):
            continue
        recorded = dict(entry["files"])
        if all(n in recorded and holds(p, recorded[n]) for n, p in named_at.items()) and all(
                (p := path_of(n)) is not None and holds(p, sha) for n, sha in entry["files"]) and code_ran.hit(entry.get("code")):
            code_ran._handed(frozenset(path_of(n) for n, _sha in entry["files"]))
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
    handed = {os.path.abspath(p) for p in named}
    inputs = ran.data_sums()
    read = ({p for p in record.paths if os.path.isfile(p)} | set(inputs)) - handed
    if (read | handed) & written:
        log("  %s: not kept (the call rewrites a file it reads)" % label)
        return value
    files = sorted((n, read_sha(p)) for n, p in named_at.items()) + sorted((name_of(p), read_sha(p)) for p in read)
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
    files = dict(ran.data_sums())
    files.update((p, read_sha(p)) for p in record.paths if os.path.isfile(p))
    code_ran.settle()
    return value, sorted(files.items()), code


class TaskStore:
    """The results of a step's tasks kept by what they read (bake-speed 2026-12-03: the cave shell's storeys, bake/cave_shell/step.py). A task is a
    pure function of its arguments, handed over as bytes (a pickle: exact); the key holds the Python, numpy and pickle versions, the checkout, the bytes
    of the files `named` (what the code reads when it is imported: no task can record those), the task's name and its arguments. An entry also holds the
    files the task opened while it ran and the code the step had run (recorded()), and hits only while each file still reads the same and each code
    file has its sum (code_ran.hit(): an entry without a code set is made again). So a hit is the value the task would return: nothing is assumed untouched.
    Under store_paths.cache("bake-tasks/<label>"); MUME_BAKE_CALL_CACHE=off: no store (open() returns None). prune() keeps the entries a run used
    and, of the others, the newest within KEEP_BYTES."""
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
        digest = hashlib.sha256(VERSION + b"tasks 2\0")
        digest.update(os.path.realpath(CHECKOUT).encode() + b"\0")
        digest.update(("%s %s %s" % (sys.version, numpy.__version__, pickle.format_version)).encode())
        for path in named:
            digest.update(b"\0" + os.path.abspath(path).encode() + b"\0" + file_sha(path).encode())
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
        try:
            with open(path, "rb") as handle:
                entry = pickle.load(handle)
        except (OSError, pickle.UnpicklingError, EOFError, AttributeError, ValueError):
            return MISS
        if not all(holds(p, sha) for p, sha in entry["files"]) or not code_ran.hit(entry.get("code")):
            return MISS
        code_ran._handed(frozenset(p for p, _sha in entry["files"]))
        self.used.add(key)
        return entry["value"]

    def save(self, key, value, files, code=None):
        if not enabled():
            return
        path = self.path(key)
        try:
            partial = "%s.%d.part" % (path, os.getpid())
            with open(partial, "wb") as handle:
                pickle.dump({"files": list(files), "value": value, "code": code}, handle, protocol=pickle.HIGHEST_PROTOCOL)
            os.replace(partial, path)
            self.used.add(key)
        except OSError as error:
            log("  ! the task store (%s) was not written: %s" % (self.folder, error))

    def prune(self, keep_bytes=None):
        """Remove the entries this run did not use beyond `keep_bytes` (KEEP_BYTES) of them, the oldest first; returns how many."""
        room, removed = self.KEEP_BYTES if keep_bytes is None else keep_bytes, 0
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


def roots(*, map_path=None, edges_path=None, overlays_dir=None, out_dir=None):
    """The roles of a plan's handed files and folders (kept()'s `roots`)."""
    return {"map": map_path, "edges": edges_path, "overlays": overlays_dir, "out": out_dir}
