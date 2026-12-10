"""A bake call kept by what it reads (bake-speed, 2026-11-10). A release makes some plans more than once with the same inputs: the side plan
(side_compose.extras) in stage 1's real pass and again in stage 2, whose notch moves no floor the plan reads; each such call costs seconds.
kept() returns the kept result when nothing the call reads changed, else calls it and keeps the result.

The key: the code the call runs (bake/manifest.py code_key() of `code`, the import graph), the call's arguments (`args`, canonical JSON), and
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

from bake.common import env, log

VERSION = b"call-cache 1"
KEEP = 4


def cache_dir(label):
    if env("MUME_BAKE_CALL_CACHE", "on") == "off":
        return None
    from bake import paths as store_paths
    return store_paths.cache(os.path.join("bake-calls", label))


def file_sha(path):
    digest = hashlib.sha256()
    try:
        with open(path, "rb") as handle:
            for block in iter(lambda: handle.read(1 << 20), b""):
                digest.update(block)
    except OSError:
        return "missing"
    return digest.hexdigest()


def files_under(folder):
    return [p for p in sorted(glob.glob(os.path.join(folder, "**", "*"), recursive=True)) if os.path.isfile(p)]


CHECKOUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))      # this checkout (worktree): every entry is scoped to it


def _base_key(code, args):
    """The key before the files: the code, the arguments and the checkout. The checkout is in it because a call also reads files of its own
    checkout that are not named (data/world/bake.json, the vocabularies): an entry made in another worktree records ITS copies, unchanged
    there, and would hit for this one whatever this one's hold (the class of pkg-1112a's stale edges, 2026-11-11)."""
    from bake import manifest
    digest = hashlib.sha256(VERSION)
    digest.update(os.path.realpath(CHECKOUT).encode() + b"\0")
    digest.update(manifest.code_key(*code, stop=manifest.NO_BYTES).encode())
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
    """(name_of, path_of) of a call's files: a file under or beside a root (`roots`: {role: path}) by its role, as bake/reads.py names a
    run's handed files, so that the release's scratch folder, a new path each release, is no part of a key; the rest by its path. A
    path two roles share goes by the first of them in `roots`' order."""
    from bake import paths, reads
    held = {}
    for role, path in (roots or {}).items():
        if path:
            held.setdefault(os.path.abspath(path), role)
    by_role = {role: os.path.abspath(path) for role, path in (roots or {}).items() if path}
    name_of = reads._namer(held, os.path.abspath(paths.scratch(create=False)))
    return name_of, lambda name: reads._path_of(name, by_role)


def kept(label, code, args, named, outputs, call, roots=None):
    """call()'s return value, its files `outputs` written, from the cache when an entry of `label` for this code and `args` has every file it
    read still reading the same; else call() runs and is kept. `roots` ({role: path}): the call's handed files and folders, which name
    every file it reads (_names()), so an entry made in one release's scratch folder hits in the next."""
    folder = cache_dir(label)
    if folder is None:
        return call()
    base = _base_key(code, args)
    name_of, path_of = _names(roots)
    before = {name_of(os.path.abspath(p)): file_sha(p) for p in named}
    for path in sorted(glob.glob(os.path.join(folder, base + "-*.pkl")), key=os.path.getmtime, reverse=True):
        try:
            with open(path, "rb") as handle:
                entry = pickle.load(handle)
        except (OSError, pickle.UnpicklingError, EOFError):
            continue
        recorded = dict(entry["files"])
        if all(recorded.get(n) == sha for n, sha in before.items()) and all(
                (p := path_of(n)) is not None and file_sha(p) == sha for n, sha in entry["files"]):
            for out, data in zip(outputs, entry["outputs"]):
                os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
                with open(out, "wb") as handle:
                    handle.write(data)
            os.utime(path)
            log("  %s: read back from the call cache (%s)" % (label, base[:12]))
            return entry["value"]
    with _Record() as record:
        value = call()
    written = {os.path.abspath(p) for p in outputs}
    handed = {os.path.abspath(p) for p in named}
    read = {p for p in record.paths if os.path.isfile(p)} - handed
    if (read | handed) & written:
        log("  %s: not kept (the call rewrites a file it reads)" % label)
        return value
    files = sorted(before.items()) + sorted((name_of(p), file_sha(p)) for p in read)
    data = []
    for out in outputs:
        with open(out, "rb") as handle:
            data.append(handle.read())
    path = os.path.join(folder, "%s-%s.pkl" % (base, hashlib.sha256(json.dumps(files).encode()).hexdigest()[:16]))
    try:
        partial = "%s.%d.part" % (path, os.getpid())
        with open(partial, "wb") as handle:
            pickle.dump({"files": files, "outputs": data, "value": value}, handle, protocol=pickle.HIGHEST_PROTOCOL)
        os.replace(partial, path)
        for old in sorted(glob.glob(os.path.join(folder, "*.pkl")), key=os.path.getmtime, reverse=True)[KEEP:]:
            os.remove(old)
    except OSError as error:
        log("  ! the call cache (%s) was not written: %s" % (label, error))
    return value


MISS = object()        # TaskStore.load(): no entry


def recorded(call):
    """(call()'s value, [(path, sha256)] of the files it opened for reading): what a task run in a pool's process hands back for TaskStore.save()."""
    with _Record() as record:
        value = call()
    return value, sorted((p, file_sha(p)) for p in record.paths if os.path.isfile(p))


class TaskStore:
    """The results of a step's tasks kept by what they read (bake-speed 2026-12-03: the cave shell's storeys, bake/cave_shell/step.py). A task is a
    pure function of its arguments, handed over as bytes (a pickle: exact), run by `code` (entry modules: their import graph, bake/manifest.py
    code_key()); the key holds the code, the Python, numpy and pickle versions, the checkout, the bytes of the files `named` (what the code reads when
    it is imported: no task can record those), the task's name and its arguments. An entry also holds the files the task opened while it ran
    (recorded()), and hits only while each still reads the same. So a hit is the value the task would return: nothing is assumed untouched.
    Under store_paths.cache("bake-tasks/<label>"); MUME_BAKE_CALL_CACHE=off: no store (open() returns None). prune() keeps the entries a run used
    and, of the others, the newest within KEEP_BYTES."""
    KEEP_BYTES = 1 << 30

    @classmethod
    def open(cls, label, code, named=()):
        if env("MUME_BAKE_CALL_CACHE", "on") == "off":
            return None
        from bake import paths as store_paths
        return cls(store_paths.cache(os.path.join("bake-tasks", label)), code, named)

    def __init__(self, folder, code, named=()):
        import sys
        import numpy
        from bake import manifest
        os.makedirs(folder, exist_ok=True)
        self.folder, self.used = folder, set()
        digest = hashlib.sha256(VERSION + b"tasks 1\0")
        digest.update(os.path.realpath(CHECKOUT).encode() + b"\0")
        digest.update(manifest.code_key(*code, stop=manifest.NO_BYTES).encode())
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
        if any(file_sha(p) != sha for p, sha in entry["files"]):
            return MISS
        self.used.add(key)
        return entry["value"]

    def save(self, key, value, files):
        path = self.path(key)
        try:
            partial = "%s.%d.part" % (path, os.getpid())
            with open(partial, "wb") as handle:
                pickle.dump({"files": list(files), "value": value}, handle, protocol=pickle.HIGHEST_PROTOCOL)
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


def land_files(out_dir):
    """The land objects the bake compiled into `out_dir` (bake/landform_field.py: the sides' hill land reads them), part of a key."""
    from bake import landform_field
    return [os.path.join(out_dir, landform_field.GROUPS), os.path.join(out_dir, landform_field.ROOMS)]


def record_file(out_dir, record_dir=None):
    """The file of the desolation record a plan reads (bake/desolation.py load_states(): `record_dir`'s cover.json, default `out_dir`'s), part of
    a key by its role and bytes: an entry made on a record that reads otherwise never hits, nor one made without the file once it is there."""
    return os.path.join(record_dir or out_dir, "cover.json")


def roots(map_path, edges_path, overlays_dir, out_dir, record_dir=None):
    """The roles of a plan's handed files and folders (kept()'s `roots`). The desolation record's folder is its own role only when it is
    not the output folder (stage 1 names stage 2's folder, bake/release.sh); where it is, the record goes as `out/cover.json`."""
    out = {"map": map_path, "edges": edges_path, "overlays": overlays_dir, "out": out_dir}
    if record_dir and os.path.realpath(record_dir) != os.path.realpath(out_dir):
        out["record"] = record_dir
    return out


def side_plan(map_path, edges_path, floors, overlays_dir, out_dir, landforms=None, off=(), record_dir=None):
    """side_compose.extras() (world_bake.fine_field_stage), kept: sides.json written into `out_dir`, the report returned."""
    from bake import side_compose
    return kept("side_compose", ("bake.side_compose", "bake.landform_field", "bake.lexicon"), [floors, landforms or {}, sorted(str(r) for r in off or ())],
                [map_path, edges_path] + files_under(overlays_dir) + land_files(out_dir) + [record_file(out_dir, record_dir)], [os.path.join(out_dir, "sides.json")],
                lambda: side_compose.extras(map_path, edges_path, floors, overlays_dir, out_dir, landforms, off, record_dir),
                roots(map_path, edges_path, overlays_dir, out_dir, record_dir))


def coarse_plan(map_path, edges_path, floors, overlays_dir, out_dir, record_dir=None):
    """coarse_bodies.extras() (world_bake.fine_field_stage), kept: masses.json and the marked edges.json.gz written into `out_dir`, (ridge
    records, report) returned. Stage 2 plans on stage 1's floors: read back."""
    from bake import coarse_bodies
    return kept("coarse_bodies", ("bake.coarse_bodies", "bake.spaces", "bake.landform_field"), [floors], [map_path, edges_path] + files_under(overlays_dir) + land_files(out_dir) + [record_file(out_dir, record_dir)],
                [os.path.join(out_dir, "masses.json"), os.path.join(out_dir, "edges.json.gz")],
                lambda: coarse_bodies.extras(map_path, edges_path, floors, overlays_dir, out_dir, record_dir),
                roots(map_path, edges_path, overlays_dir, out_dir, record_dir))
