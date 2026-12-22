"""The surface's state before the ledges' notch (and the fine grid's stamping before it), kept by its inputs' hash, so that a release's
stage 2 does not stamp the rooms nor solve the surface again (FEAT.107).

A release bakes twice (bake/release.sh): stage 1 the land without ledges, stage 2 the same inputs with the ledges' courses the
client planned on stage 1's land. The courses count only in surface_bake.build()'s notch (notch_ledges(), after the crags and the blades)
and in what follows it, so everything build() does before the notch is the same in both stages: about 120 s of stage 2. Stage 1 (step 5, world_bake.py --keep) keeps that state in its
out/keep and stage 2 (step 7, --kept) reads it back from its in/keep when the key matches (Keep: a miss fails stage 2, which never makes
stage 1's state again); then runs the notch and the rest as before. fine_stage.fine_stamp() (the rooms stamped, settled, the hand's floors, the mountains' field: about
60 s) is kept the same way in DIR/stamp. The bytes are the same: the state is a pickle of exact values (the grid in float32, the cut bits,
the water, the held points, the tiles' stats and the fork context surface_bake's modules read, the SurfaceContext), restored into the same objects.

The key is the sha256 of the Python and numpy versions, the mode, the tiles asked for, and the inputs (a pickle) without `ledges`. The code is
not in it: an entry keeps the files its making ran with their sums (code_ran.code()) and is read back only while every one has its sum.
Any change makes a new entry; the folder keeps the newest KEEP. The values are keyed as canonical() reads them (a set by its members,
not its order, which a stage snapshot's restore changes), part by part (key_parts()): an entry keeps its parts beside it, and a miss
logs which parts changed (BAKE.4). The stamp's key holds of `solved` only what fine_stamp() reads (fine_stage.STAMP_READS), and the
state hands back what fine_stamp() adds to `solved`, merged in one place for a hit and a miss."""
from __future__ import annotations

import contextlib
import glob
import hashlib
import io
import json
import os
import pickle
import sys
from typing import NamedTuple

import numpy as np


HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
TOOLS = os.path.join(PROJECT, "tools")
KEEP = 1
VERSION = b"surface-resume 4"


STORE_KINDS = ("land_keep.surface", "land_keep.stamp")
STORE_BY = "land.keep"
CHUNK_BYTES = 64 * 1024 * 1024


class NotKept(RuntimeError):
    """A step that reads a state only (Keep.fixed) found none under its key: the step before it did not make this state."""


class StoreKeep(NamedTuple):
    slot: str = "surface"
    fixed: bool = False
    store_path: str | None = None

    def kind(self):
        return "land_keep." + self.slot

    def within(self, name):
        return self._replace(slot=name)

    def load(self, key, parts=None, say=None):
        from bake.shared import code_ran, common, paths, reads
        from bake.shared.store import NoStore, Store
        if not self.fixed and common.env("MUME_BAKE_CALL_CACHE") == "off":
            return None
        kind = self.kind()
        path = self.store_path or paths.bake_store()
        try:
            store = Store(path, create=False)
        except NoStore:
            if self.fixed:
                raise NotKept("store %s holds no %s state under %s" % (path, kind, key[:12]))
            return None
        try:
            tx = store.reader()
            meta = tx.get(kind, "meta")
            if not isinstance(meta, dict) or meta.get("key") != key:
                if parts is not None and say is not None:
                    before = meta.get("parts") if isinstance(meta, dict) else None
                    if isinstance(before, dict):
                        differ = sorted(name for name in set(before) | set(parts) if before.get(name) != parts.get(name))
                        why = "changed since %s: %s" % (str(meta.get("key", ""))[:12], ", ".join(differ) or "nothing")
                    else:
                        why = "nothing kept before"
                    say("  %s: no state kept under %s; %s" % (self.slot, key[:12], why))
                state = None
            else:
                seen = meta.get("reads")
                moved = [read[1] for read in seen if not reads.unchanged([read])] if seen else []
                recorded = meta.get("code")
                if moved:
                    if say is not None:
                        say("  %s: the state under %s read files that changed: %s" % (self.slot, key[:12], ", ".join(moved[:4])))
                    state = None
                elif not code_ran.hit(recorded):
                    if say is not None:
                        say("  %s: the state under %s was made by other code: %s" % (
                            self.slot, key[:12], ", ".join(code_ran.changed_files(recorded)[:4]) if recorded else "no code recorded"))
                    state = None
                else:
                    reads.hand_on(seen or ())
                    n = int(meta["chunks"])
                    chunks = []
                    for i in range(n):
                        chunk = tx.get_bytes(kind, "pkl:%d" % i)
                        if chunk is None:
                            chunks = None
                            break
                        chunks.append(chunk)
                    if chunks is None:
                        state = None
                    else:
                        data = b"".join(chunks)
                        expected = int(meta.get("bytes", len(data)))
                        state = pickle.loads(data) if len(data) == expected else None
        finally:
            store.close()
        if state is None and self.fixed:
            raise NotKept("store %s holds no %s state under %s: stage 1 keeps it (--keep-store), stage 2 reads it only (--kept-store)" % (path, kind, key[:12]))
        return state

    def save(self, key, state, parts=None, reads=None, code=None):
        if self.fixed:
            raise NotKept("store %s is read only (--kept-store): no state is kept there" % self.kind())
        from bake.shared import paths
        from bake.shared.store import Store
        kind = self.kind()
        data = pickle.dumps(state, protocol=pickle.HIGHEST_PROTOCOL)
        chunks = [data[i:i + CHUNK_BYTES] for i in range(0, len(data), CHUNK_BYTES)] or [b""]
        meta = {"key": key, "parts": parts, "reads": reads, "code": code, "chunks": len(chunks), "bytes": len(data)}
        store = Store(self.store_path or paths.bake_store())
        try:
            with store.tx() as tx:
                tx.put(kind, "meta", meta, STORE_BY)
                keep_keys = {"meta"}
                for i, part in enumerate(chunks):
                    k = "pkl:%d" % i
                    keep_keys.add(k)
                    tx.put_bytes(kind, k, part, STORE_BY)
                for old in tx.keys(kind):
                    if old not in keep_keys:
                        tx.remove(kind, old, STORE_BY)
        finally:
            store.close()


class Keep(NamedTuple):
    """Where a release step keeps its states (tile_keep.resume_of()): stage 1 in its out/ (`fixed` False: it makes and keeps them), stage 2
    from its in/ (`fixed`: it reads them only, and a miss is NotKept, never stage 1's work made again)."""
    folder: str
    fixed: bool = False

    def within(self, name):
        return self._replace(folder=os.path.join(self.folder, name))

    def load(self, key, parts=None, say=None):
        state = load(self.folder, key, parts, say)
        if state is None and self.fixed:
            raise NotKept("%s holds no state under %s: stage 1 keeps it (world_bake.py --keep), stage 2 reads it only (--kept)" % (self.folder, key[:12]))
        return state

    def save(self, key, state, parts=None, reads=None, code=None):
        if self.fixed:
            raise NotKept("%s is read only (--kept): no state is kept there" % self.folder)
        save(self.folder, key, state, parts, reads=reads, code=code)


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


def value_bytes(value):
    # a pickle without its memo (Pickler.fast): the values alone, whichever objects they share (stage 2's read back from a pickle shares
    # otherwise than stage 1's made in place)
    buffer = io.BytesIO()
    pickler = pickle.Pickler(buffer, protocol=4)
    pickler.fast = True
    pickler.dump(canonical(value))
    return buffer.getvalue()


def key_parts(label, values, files=()):
    """{part: sha256} of a state's key: `label`, the Python and numpy versions, each of `values` ({name: value}, or a list named by position;
    canonical()) and the bytes of each of `files` (paths; None and missing ones count as such). key_of_parts() joins them; a miss names the
    parts that changed (load()). The code is not in the key: an entry keeps the code set its making recorded (save()'s `code`, bake/shared/code_ran.py)
    and load() reads it back only while every file of it has its sum. The data files the code reads itself, at its import or while it runs, are
    checked beside the key (save()'s `reads`)."""
    def sha(*chunks):
        digest = hashlib.sha256(VERSION)
        for chunk in chunks:
            digest.update(b"\0" + str(len(chunk)).encode() + b"\0")
            digest.update(chunk)
        return digest.hexdigest()

    parts = {"label": sha(label.encode())}
    parts["versions"] = sha(("%s %s" % (sys.version, np.__version__)).encode())
    named = values.items() if isinstance(values, dict) else ((str(i), v) for i, v in enumerate(values))
    for name, value in named:
        parts["value " + name] = sha(value_bytes(value))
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


def key_of_values(label, values, files=()):
    """The key of a state made from `values` and `files` (key_parts())."""
    return key_of_parts(key_parts(label, values, files))


def load(folder, key, parts=None, say=None):
    """The state kept under `key`, or None. A state saved with the reads of its making (save()) is read back only while every one of
    them reads the same (bake/shared/reads.py unchanged()). On a miss with `parts` (key_parts()) and `say`, says which parts differ from the
    newest entry's kept beside it (save() with parts), or which files read otherwise."""
    from bake.shared import reads
    path, seen = os.path.join(folder, key + ".pkl"), ()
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
    if not held_code(folder, key, say, name):
        return None
    reads.hand_on(seen)
    with open(path, "rb") as handle:
        return pickle.load(handle)


def held_code(folder, key, say=None, name=""):
    """Whether the code set the entry `key` of `folder` recorded (save()'s `code`) has every sum now; its files join the records running
    (code_ran.hit()). An entry without a set is not read back."""
    from bake.shared import code_ran
    path = os.path.join(folder, key + ".code.json")
    recorded = None
    if os.path.exists(path):
        with open(path) as handle:
            recorded = json.load(handle)
    if code_ran.hit(recorded):
        return True
    if say is not None:
        say("  %s: the state under %s was made by other code: %s" % (
            name, key[:12], ", ".join(code_ran.changed_files(recorded)[:4]) if recorded else "no code recorded"))
    return False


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


@contextlib.contextmanager
def making(label):
    """The one record of a kept result's making: (its data reads, its code record). The code record is a span, so the code of every step record
    run inside it joins it: the state is keyed by its inputs, never by what the inner steps made, so all of their code made it. At the end the
    reads also hold the files the code record knows and the making did not open (reads.Recording.hold())."""
    from bake.shared import code_ran, reads
    with reads.recording() as made, code_ran.span(label) as record:
        yield made, record
    made.hold(record.handed_data())


def _write(path, data):
    partial = "%s.%d.part" % (path, os.getpid())
    with open(partial, "wb") as handle:
        handle.write(data)
    os.replace(partial, path)


def save(folder, key, state, parts=None, keep=None, reads=None, code=None):
    """`state` kept under `key` (written whole, then renamed), with its `parts` (key_parts()) beside it when given, the reads of its
    making (`reads`: bake/shared/reads.py data_fingerprint()) and the code it ran (`code`: a code_ran record's code(): {file name: sum}),
    which load() checks; the older entries beyond `keep` (KEEP) and the half-written
    ones of dead processes removed."""
    os.makedirs(folder, exist_ok=True)
    sweep_parts(folder)
    made_code = os.path.join(folder, key + ".code.json")
    made_reads = os.path.join(folder, key + ".reads.json")
    for old in (made_code, made_reads):
        if os.path.exists(old):
            os.remove(old)
    if parts is not None:
        _write(os.path.join(folder, key + ".parts.json"), json.dumps(parts, indent=0, sort_keys=True).encode())
    path = os.path.join(folder, key + ".pkl")
    _write(path, pickle.dumps(state, protocol=pickle.HIGHEST_PROTOCOL))
    if reads is not None:
        _write(made_reads, json.dumps(reads).encode())
    if code:
        _write(made_code, json.dumps(code, sort_keys=True).encode())
    for old in sorted(glob.glob(os.path.join(folder, "*.pkl")), key=os.path.getmtime, reverse=True)[KEEP if keep is None else keep:]:
        for name in (old, old[:-len(".pkl")] + ".parts.json", old[:-len(".pkl")] + ".reads.json", old[:-len(".pkl")] + ".code.json"):
            try:
                os.remove(name)
            except OSError:
                pass
