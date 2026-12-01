"""A bake call kept by what it reads (bake-speed, 2026-11-10). A release makes some plans more than once with the same inputs: the side plan
(side_compose.extras) in stage 1's real pass and again in stage 2, whose notch moves no floor the plan reads; each such call costs seconds.
kept() returns the kept result when nothing the call reads changed, else calls it and keeps the result.

The key: the code the call runs (bake/manifest.py code_key() of `code`, the import graph), the call's arguments (`args`, canonical JSON), and
the bytes of every file the call opened for reading (recorded through builtins.open: gzip, json and ElementTree go through it), plus the files
`named` outright (a reader in C would escape the record). An entry holds the bytes of each file the call writes (`outputs`) and its return
value; a hit writes the same bytes, so the bake's output is byte for byte the call's. Kept under store_paths.cache("bake-calls/<label>")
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


def kept(label, code, args, named, outputs, call):
    """call()'s return value, its files `outputs` written, from the cache when an entry of `label` for this code and `args` has every file it
    read still reading the same; else call() runs and is kept."""
    folder = cache_dir(label)
    if folder is None:
        return call()
    base = _base_key(code, args)
    before = {os.path.abspath(p): file_sha(p) for p in named}       # an input the call rewrites (an output) is keyed as it was read
    for path in sorted(glob.glob(os.path.join(folder, base + "-*.pkl")), key=os.path.getmtime, reverse=True):
        try:
            with open(path, "rb") as handle:
                entry = pickle.load(handle)
        except (OSError, pickle.UnpicklingError, EOFError):
            continue
        recorded = dict(entry["files"])
        # A hit needs this call's own named files read as the entry read them, not only the entry's files unchanged: an entry made from
        # another edges file (another path) would else hit and write back that file's marked copy (pkg-1112a shipped edges with no Mirdain).
        if all(recorded.get(p) == sha for p, sha in before.items()) and all(file_sha(p) == sha for p, sha in entry["files"]):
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
    files = sorted(before.items()) + sorted((p, file_sha(p)) for p in record.paths - set(before) - written if os.path.isfile(p))
    if any(p in written for p, _ in files):
        log("  %s: not kept (the call rewrites a file it reads)" % label)
        return value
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


def land_files(out_dir):
    """The land objects the bake compiled into `out_dir` (bake/landform_field.py: the sides' hill land reads them), part of a key."""
    from bake import landform_field
    return [os.path.join(out_dir, landform_field.GROUPS), os.path.join(out_dir, landform_field.ROOMS)]


def side_plan(map_path, edges_path, floors, overlays_dir, out_dir, landforms=None, off=()):
    """side_compose.extras() (world_bake.fine_field_stage), kept: sides.json written into `out_dir`, the report returned."""
    from bake import side_compose
    return kept("side_compose", ("bake.side_compose", "bake.landform_field", "bake.lexicon"), [floors, landforms or {}, sorted(str(r) for r in off or ())],
                [map_path, edges_path] + files_under(overlays_dir) + land_files(out_dir), [os.path.join(out_dir, "sides.json")],
                lambda: side_compose.extras(map_path, edges_path, floors, overlays_dir, out_dir, landforms, off))


def coarse_plan(map_path, edges_path, floors, overlays_dir, out_dir):
    """coarse_bodies.extras() (world_bake.fine_field_stage), kept: masses.json and the marked edges.json.gz written into `out_dir`, (ridge
    records, report) returned. Stage 2 plans on stage 1's floors: read back."""
    from bake import coarse_bodies
    return kept("coarse_bodies", ("bake.coarse_bodies", "bake.spaces", "bake.landform_field"), [floors], [map_path, edges_path] + files_under(overlays_dir) + land_files(out_dir),
                [os.path.join(out_dir, "masses.json"), os.path.join(out_dir, "edges.json.gz")],
                lambda: coarse_bodies.extras(map_path, edges_path, floors, overlays_dir, out_dir))
