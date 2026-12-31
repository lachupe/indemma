"""The states step 5 keeps for its own next run (FEAT.107): the fine grid's stamping (bake/land/fine_stage.py fine_stamp()) and the solved surface
(bake/surface/surface_bake.py solved_surface()), each by its inputs' hash, so that a bake whose land inputs did not move neither stamps the rooms
nor solves the surface again.

A state is a kind of the piece store (StoreKeep: `land_keep.stamp`, `land_keep.surface`), one state a kind: a pickle of exact values in chunks (the
surface's is the grid in float32, the cut bits, the water, the borders and the fork context surface_bake's modules read, the SurfaceContext),
restored into the same objects: the same bytes as a run that made it. No clock and no count of what a run read back is in it. Step 5 writes them
beside its next work (kept_beside()).

The key is the sha256 of the Python and numpy versions, the mode, the tiles asked for and the inputs (a pickle). The code is not in it: a state
keeps the files its making ran with their sums (code_ran.code()) and is read back only while every one has its sum. The values are keyed as
canonical() reads them (a set by its members, not its order, which a stage snapshot's restore changes), part by part (key_parts()): a state
keeps its parts beside it, and a miss logs which parts changed (BAKE.4). The stamp's key holds of `solved` only what fine_stamp() reads
(fine_stage.STAMP_READS), and the state hands back what fine_stamp() adds to `solved`, merged in one place for a hit and a miss.

The story passes' shifts are kept in a folder by the same keys (save(), changed(); bake/shared/story_cache.py)."""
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


VERSION = b"surface-resume 4"


STORE_KINDS = ("land_keep.surface", "land_keep.stamp")
STORE_BY = "land.keep"
CHUNK_BYTES = 64 * 1024 * 1024


class StoreKeep(NamedTuple):
    slot: str = "surface"
    store_path: str | None = None

    def kind(self):
        return "land_keep." + self.slot

    def within(self, name):
        return self._replace(slot=name)

    def path(self):
        from bake.shared import paths
        return self.store_path or paths.bake_store()

    def load(self, key, parts=None, say=None):
        from bake.shared import code_ran, common, reads
        from bake.shared.store import NoStore, Store
        if common.env("MUME_BAKE_CALL_CACHE") == "off":
            return None
        kind = self.kind()
        try:
            store = Store(self.path(), create=False)
        except NoStore:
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
                seen, recorded = meta["reads"], meta["code"]
                moved = [read[1] for read in seen if not reads.unchanged([read])]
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
                    reads.hand_on(seen)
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
        return state

    def save(self, key, state, parts, reads, code):
        from bake.shared import common
        from bake.shared.store import Store
        kind, clock = self.kind(), common.Clock()
        data = pickle.dumps(state, protocol=pickle.HIGHEST_PROTOCOL)
        clock.lap("pickled")
        view, starts = memoryview(data), range(0, len(data), CHUNK_BYTES)
        meta = {"key": key, "parts": parts, "reads": reads, "code": code, "chunks": len(starts), "bytes": len(data)}
        store = Store(self.path())
        try:
            with store.tx() as tx:
                tx.put(kind, "meta", meta, STORE_BY)
                keep_keys = {"meta"}
                for i, start in enumerate(starts):
                    k = "pkl:%d" % i
                    keep_keys.add(k)
                    tx.put_bytes(kind, k, view[start:start + CHUNK_BYTES], STORE_BY)
                for old in tx.keys(kind):
                    if old not in keep_keys:
                        tx.remove(kind, old, STORE_BY)
        finally:
            store.close()
        clock.lap("put")
        common.log(clock.line("%s kept, %d MB" % (kind, len(data) >> 20)))


def kept_beside(beside, name, write, path, held=False):
    """write() run now, or by `beside` (beside.Beside) in a process of its own while the step goes on. It writes what the step keeps for its
    next run into the store at `path` and hands nothing back, so what the step makes is the same either way. `held`: Beside.begin()'s."""
    if beside is None:
        write()
    else:
        beside.begin(name, write, store=path, keeps=True, held=held)


def parts_of(inputs, mode, tiles):
    """key_parts() of the surface state: one part per input, so a miss names the inputs that changed. Not the worker count: the bytes do not
    depend on it (tests.test_bake_speedups.SurfaceWorkers)."""
    values = {"mode": repr((mode, None if tiles is None else sorted(tiles)))}
    values.update(inputs)
    return key_parts("surface", values)


def miniatures_of(spaces):
    """{room: terrace id} in room order (FIX.341): canonical() keeps dict order, and a snapshot restore reorders `spaces`."""
    return dict(sorted((room, str(sid)) for sid, e in (spaces or {}).items() for room in e["rooms"]))


class ObjectArray(TypeError):
    """An array of objects in a key or a stamp: its bytes are places in memory, another in every run."""


def canonical(value):
    """`value` as the key reads it: a set (or frozenset) as its members sorted, an array as its dtype, shape and C-order bytes, the
    rest as it is (dicts keep their order, which the bake's loops follow). A set's order is its insertion history's, not its value:
    one restored from a pickle (a stage snapshot, world_bake.py --from-stage) iterates otherwise than the one the bake made, and its
    pickle differs (BAKE.4). An array of objects is refused (ObjectArray): hand it as a list or a text."""
    if isinstance(value, (set, frozenset)):
        items = [canonical(v) for v in value]
        return ("set", sorted(items, key=repr))
    if isinstance(value, np.ndarray):
        if value.dtype.hasobject:
            raise ObjectArray("an array of objects (%s, shape %s): its bytes are places in memory" % (value.dtype.str, value.shape))
        return ("array", value.dtype.str, value.shape, np.ascontiguousarray(value).tobytes())
    if isinstance(value, dict):
        return {k: canonical(v) for k, v in value.items()}
    if isinstance(value, list):
        return [canonical(v) for v in value]
    if isinstance(value, tuple):
        return tuple(canonical(v) for v in value)
    return value


def unshared(value):
    """`value` as a pickle without its memo (Pickler.fast): the values alone, whichever objects they share."""
    buffer = io.BytesIO()
    pickler = pickle.Pickler(buffer, protocol=4)
    pickler.fast = True
    pickler.dump(value)
    return buffer.getvalue()


def value_bytes(value):
    """What a key or a stamp reads of `value`: canonical(), unshared()."""
    return unshared(canonical(value))


def key_parts(label, values, files=()):
    """{part: sha256} of a state's key: `label`, the Python and numpy versions, each of `values` ({name: value}, or a list named by position;
    canonical()) and the bytes of each of `files` (paths; None and missing ones count as such). key_of_parts() joins them; a miss names the
    parts that changed. The code is not in the key: a state keeps the code set its making recorded (StoreKeep.save()'s `code`, bake/shared/code_ran.py)
    and is read back only while every file of it has its sum. The data files the code reads itself, at its import or while it runs, are
    checked beside the key (`reads`)."""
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
        try:
            parts["value " + name] = sha(value_bytes(value))
        except ObjectArray as refused:
            raise ObjectArray("%s: value %s holds %s" % (label, name, refused)) from refused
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


def changed(folder, parts):
    """What differs between `parts` and the newest entry's parts kept in `folder`: a line for the log."""
    kept = sorted(glob.glob(os.path.join(folder, "*.parts.json")), key=os.path.getmtime, reverse=True)
    if not kept:
        return "nothing kept before"
    try:
        with open(kept[0]) as handle:
            before = json.load(handle)
    except (OSError, ValueError):
        return "previous entry unreadable"
    if not isinstance(before, dict):
        return "previous entry unreadable"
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
def making(label, callers=True):
    """The one record of a kept result's making: (its data reads, its code record). The code record is a span, so the code of every step record
    run inside it joins it: the state is keyed by its inputs, never by what the inner steps made, so all of their code made it. At the end the
    reads also hold the files the code record knows and the making did not open (reads.Recording.hold()). `callers` False: the functions on the stack
    are no part of the making, for a result keyed by every value they hand it."""
    from bake.shared import code_ran, reads
    with reads.recording() as made, code_ran.span(label, callers=callers) as record:
        yield made, record
    made.hold(record.handed_data())


def _write(path, data):
    partial = "%s.%d.part" % (path, os.getpid())
    with open(partial, "wb") as handle:
        handle.write(data)
    os.replace(partial, path)


def save(folder, key, state, parts, reads, keep=1):
    """`state` kept under `key` in `folder` (written whole, then renamed), with its `parts` (key_parts()) and the reads of its making (`reads`:
    bake/shared/reads.py data_fingerprint()) beside it. The state is written last: an entry that has one is whole. The older entries beyond
    `keep` and the half-written ones of dead processes removed."""
    os.makedirs(folder, exist_ok=True)
    sweep_parts(folder)
    path = os.path.join(folder, key + ".pkl")
    if os.path.exists(path):
        os.remove(path)
    _write(os.path.join(folder, key + ".parts.json"), json.dumps(parts, indent=0, sort_keys=True).encode())
    _write(os.path.join(folder, key + ".reads.json"), json.dumps(reads).encode())
    _write(path, pickle.dumps(state, protocol=pickle.HIGHEST_PROTOCOL))
    for old in sorted(glob.glob(os.path.join(folder, "*.pkl")), key=os.path.getmtime, reverse=True)[keep:]:
        for name in (old, old[:-len(".pkl")] + ".parts.json", old[:-len(".pkl")] + ".reads.json"):
            try:
                os.remove(name)
            except OSError:
                pass
