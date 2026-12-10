"""The surface's state before the ledges' notch (and the fine grid's stamping before it), kept by its inputs' hash, so that a release's
stage 2 does not stamp the rooms nor solve the surface again (FEAT.107).

A release bakes twice (bake/release.sh): stage 1 the land without ledges, stage 2 the same inputs with the ledges' courses the
client planned on stage 1's land. The courses count only in surface_bake.build()'s notch (notch_ledges(), after the crags and the blades)
and in what follows it, so everything build() does before the notch is the same in both stages: about 120 s of stage 2. A release (world_bake.py --tile-pieces) keeps that state in keep_dir(), beside the
checkout's piece store, and reads it back when the key matches: stage 2 of the same release, and every later bake of the same inputs; then
runs the notch and the rest as before. fine_stage.fine_stamp() (the rooms stamped, settled, the hand's floors, the mountains' field: about
60 s) is kept the same way in DIR/stamp. The bytes are the same: the state is a pickle of exact values (the grid in float32, the cut bits,
the water, the held points, the tiles' stats and the fork context surface_bake's modules read, the SurfaceContext), restored into the same objects.

The key is the sha256 of the surface's code (the import graph of surface_bake, water_bake and bake.fine_stage, BAKE.2), the Python and
numpy versions, the mode, the tiles asked for, and the inputs (a pickle) without `ledges`.
Any change makes a new entry; the folder keeps the newest KEEP. The values are keyed as canonical() reads them (a set by its members,
not its order, which a stage snapshot's restore changes), part by part (key_parts()): an entry keeps its parts beside it, and a miss
logs which parts changed (BAKE.4). The stamp's key holds of `solved` only what fine_stamp() reads (fine_stage.STAMP_READS), and the
state hands back what fine_stamp() adds to `solved`, merged in one place for a hit and a miss."""
from __future__ import annotations

import glob
import hashlib
import io
import json
import os
import pickle
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.join(os.path.dirname(HERE), "tools")
KEEP = 1
VERSION = b"surface-resume 4"


def keep_dir():
    """Where a checkout keeps its states (surface, stamp, constraints): beside its piece store (bake/store.py store_path()), so they
    outlive the release that made them and the next bake of the same inputs reads them back (PERF.79)."""
    from bake.store import store_path
    return os.path.join(os.path.dirname(os.path.abspath(store_path())), "keep")


def parts_of(inputs, mode, tiles):
    """key_parts() of the surface state: one part per input, so a miss names the inputs that changed."""
    values = {"mode": repr((mode, None if tiles is None else sorted(tiles)))}
    values.update({k: v for k, v in inputs.items() if k != "ledges"})
    return key_parts("surface", values)


def key_of(inputs, mode, tiles):
    """The sha256 of everything build() reads before the notch (the module's docstring). Not the worker count: the bytes do not
    depend on it (tests.test_bake_speedups.SurfaceWorkers), so a resume made with other workers hits."""
    return key_of_parts(parts_of(inputs, mode, tiles))


def miniatures_of(spaces):
    """{room: terrace id} in room order (FIX.341): canonical() keeps dict order, and a snapshot restore reorders `spaces`, so an
    unsorted dict made stage 2 miss stage 1's state."""
    return dict(sorted((room, str(sid)) for sid, e in (spaces or {}).items() for room in e["rooms"]))


def canonical(value):
    """`value` as the key reads it: a set (or frozenset) as its members sorted, an array as its dtype, shape and C-order bytes, the
    rest as it is (dicts keep their order, which the bake's loops follow). A set's order is its insertion history's, not its value:
    one restored from a pickle (a stage snapshot, world_bake.py --from-stage) iterates otherwise than the one the bake made, and its
    pickle differs (BAKE.4: the stamp key missed every release's stage 2 so, on `in_spaces`)."""
    if isinstance(value, (set, frozenset)):
        items = [canonical(v) for v in value]
        return ("set", sorted(items, key=repr))
    if isinstance(value, np.ndarray):
        return ("array", value.dtype.str, value.shape, np.ascontiguousarray(value).tobytes())
    if isinstance(value, dict):
        return {k: canonical(v) for k, v in value.items()}
    if isinstance(value, list):
        return [canonical(v) for v in value]
    if isinstance(value, tuple):
        return tuple(canonical(v) for v in value)
    return value


def _pickled(value):
    # a pickle without its memo (Pickler.fast): the values alone, whichever objects they share (stage 2's read back from a pickle shares
    # otherwise than stage 1's made in place)
    buffer = io.BytesIO()
    pickler = pickle.Pickler(buffer, protocol=4)
    pickler.fast = True
    pickler.dump(canonical(value))
    return buffer.getvalue()


# The entry modules a state of the surface (and of the stamp) is made by: their import graph is its code (bake/manifest.py, BAKE.2).
SURFACE_CODE = ("bake.surface_bake", "bake.water_bake", "bake.fine_stage")


def surface_code():
    """The code a state of the surface (and of the stamp) depends on: the files of SURFACE_CODE's import graph."""
    from bake import manifest
    return manifest.code_and_kernels(*SURFACE_CODE, stop=manifest.NO_BYTES)


def early_inputs():
    """{input: sum} of the bake's inputs a state up to the fine field can read (manifest.INPUTS tagged read..fine_field): the data files
    the code reads at its import, which no recording of the state's making sees."""
    from bake import manifest, story_cache
    return {k: v for k, v in manifest.input_sums(None).items() if manifest.INPUTS.get(k) in story_cache.PASS_STAGES}


def key_parts(label, values, files=(), code=None, inputs=True):
    """{part: sha256} of a state's key: `label`, the code (`code`, entry modules whose import graph it is; SURFACE_CODE when None; its
    files and kernels as manifest.code_and_kernels() lists them, a module by its syntax tree without docstrings, so a comment edit keeps
    the key), the Python and numpy versions, with `inputs` the bake's early inputs (early_inputs()), each of `values` ({name: value}, or a
    list named by position; canonical()) and the bytes of each of `files` (paths; None and missing ones count as such). key_of_parts()
    joins them; a miss names the parts that changed (load()). The files the making reads at run time are checked beside the key (save()'s
    `reads`)."""
    def sha(*chunks):
        digest = hashlib.sha256(VERSION)
        for chunk in chunks:
            digest.update(b"\0" + str(len(chunk)).encode() + b"\0")
            digest.update(chunk)
        return digest.hexdigest()

    parts = {"label": sha(label.encode())}
    from bake import manifest
    for path in manifest.code_and_kernels(*(SURFACE_CODE if code is None else code), stop=manifest.NO_BYTES):
        parts["code " + os.path.relpath(path, TOOLS if path.startswith(TOOLS + os.sep) else os.path.dirname(HERE)).replace(os.sep, "/")] = sha(manifest.source_bytes(path))
    parts["versions"] = sha(("%s %s" % (sys.version, np.__version__)).encode())
    if inputs:
        parts["inputs"] = sha(json.dumps(early_inputs(), sort_keys=True).encode())
    named = values.items() if isinstance(values, dict) else ((str(i), v) for i, v in enumerate(values))
    for name, value in named:
        parts["value " + name] = sha(_pickled(value))
    for i, path in enumerate(files):
        if path and os.path.exists(path):
            with open(path, "rb") as handle:
                parts["file %d" % i] = sha(handle.read())
        else:
            parts["file %d" % i] = sha(b"no file", repr(path).encode())
    return parts


def key_of_parts(parts):
    """The key (sha256) of key_parts()' parts."""
    return hashlib.sha256(VERSION + b"\0" + json.dumps(parts, sort_keys=True).encode()).hexdigest()


def key_of_values(label, values, files=(), code=None):
    """The key of a state made from `values` and `files` by `code` (key_parts()). fine_stage.fine_stamp() and bake/mountain.py key theirs so."""
    return key_of_parts(key_parts(label, values, files, code))


def load(folder, key, parts=None, say=None):
    """The state kept under `key`, or None. A state saved with the reads of its making (save()) is read back only while every one of
    them reads the same (bake/reads.py unchanged()). On a miss with `parts` (key_parts()) and `say`, says which parts differ from the
    newest entry's kept beside it (save() with parts), or which files read otherwise."""
    from bake import reads
    path = os.path.join(folder, key + ".pkl")
    name = os.path.basename(folder.rstrip(os.sep)) or folder
    if not os.path.exists(path):
        if parts is not None and say is not None:
            say("  %s: no state kept under %s; %s" % (name, key[:12], changed(folder, parts)))
        return None
    made_reads = os.path.join(folder, key + ".reads.json")
    if os.path.exists(made_reads):
        with open(made_reads) as handle:
            seen = json.load(handle)
        moved = [read[1] for read in seen if not reads.unchanged([read])]
        if moved:
            if say is not None:
                say("  %s: the state under %s read files that changed: %s" % (name, key[:12], ", ".join(moved[:4])))
            return None
    with open(path, "rb") as handle:
        return pickle.load(handle)


def changed(folder, parts):
    """What differs between `parts` and the newest entry's parts kept in `folder`: a line for the log."""
    kept = sorted(glob.glob(os.path.join(folder, "*.parts.json")), key=os.path.getmtime, reverse=True)
    if not kept:
        return "nothing kept before"
    with open(kept[0]) as handle:
        before = json.load(handle)
    differ = sorted(name for name in set(before) | set(parts) if before.get(name) != parts.get(name))
    return "changed since %s: %s" % (os.path.basename(kept[0])[:12], ", ".join(differ) or "nothing (the entry was removed)")


def _alive(pid):
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    return True


def sweep_parts(folder):
    """Remove the half-written entries (`*.part`) of processes that no longer run: a killed bake's, which no eviction sees."""
    for partial in glob.glob(os.path.join(folder, "*.part")):
        pid = partial.rsplit(".", 2)[-2]
        if pid.isdigit() and not _alive(int(pid)):
            try:
                os.remove(partial)
            except OSError:
                pass


def save(folder, key, state, parts=None, keep=None, reads=None):
    """`state` kept under `key` (written whole, then renamed), with its `parts` (key_parts()) beside it when given and the reads of its
    making (`reads`: bake/reads.py data_fingerprint()), which load() checks; the older entries beyond `keep` (KEEP) and the half-written
    ones of dead processes removed."""
    os.makedirs(folder, exist_ok=True)
    sweep_parts(folder)
    if parts is not None:
        with open(os.path.join(folder, key + ".parts.json"), "w") as handle:
            json.dump(parts, handle, indent=0, sort_keys=True)
    made_reads = os.path.join(folder, key + ".reads.json")
    if reads is not None:
        with open(made_reads, "w") as handle:
            json.dump(reads, handle)
    elif os.path.exists(made_reads):
        os.remove(made_reads)
    path = os.path.join(folder, key + ".pkl")
    partial = "%s.%d.part" % (path, os.getpid())
    with open(partial, "wb") as handle:
        pickle.dump(state, handle, protocol=pickle.HIGHEST_PROTOCOL)
    os.replace(partial, path)
    for old in sorted(glob.glob(os.path.join(folder, "*.pkl")), key=os.path.getmtime, reverse=True)[KEEP if keep is None else keep:]:
        for name in (old, old[:-len(".pkl")] + ".parts.json", old[:-len(".pkl")] + ".reads.json"):
            try:
                os.remove(name)
            except OSError:
                pass
