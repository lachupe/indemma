"""The transformer driver (option A, ADR 0256; FABLE-per-room-bake.md B.3): one run of one step on the piece store (bake/shared/store.py).

In ONE transaction (D4): the ingest (bake/inputs/ingest.py); the calls to make (every call where the step's code key differs from the one it last
ran with, or where its declared reach is the whole map; else the calls its reach wakes for the pieces changed since its cursor); the
step's compute of those calls only; its outputs put read-on-write, the woken calls' old outputs not made again removed; the outputs index
and the cursor; then the export, read inside the same transaction. Prints one line: rooms in, calls woken, computed, outputs changed.

Each transformer passes the runner a Step with the following fields.
    NAME, INPUTS (piece kinds it reads)          its code: the set its run recorded (bake/shared/code_ran.py), kept in its step row
    REACH                                PER_CALL (a run wakes the calls its wakes() names) or WHOLE_MAP (every run computes every call and
                                         puts per piece, read-on-write: the outputs that really changed are the only ones that move)
    all_calls(got)                       every call on the map now
    wakes(changed, tx, got)              (PER_CALL only) the calls `changed` [(kind, key)] wake
    compute(calls, tx, got)              {(kind, key): value} of the outputs of `calls`; all of them, and only theirs
    POOLED                               optional, True: compute() reads `got` only (tx is None) and a call's outputs are its own: the calls run
                                         in forked workers, a part each (bake/shared/piece_runner.py), the parent alone puts
    makers(kind, key, value)             the calls that make an output (the outputs index lists it under each)
    export(tx, got, say=print)           the step's post-put hook (summary, report, or file export from the pieces)
    SKIPPABLE                            optional, True: a WHOLE_MAP step none of whose INPUTS kinds changed since its cursor, with an equal code
                                         key (its STEP_CODE row must then name every data file the rules read), computes nothing and exports (step skip,
                                         FEAT.517 worker D).
    reads_piece(kind, key)               optional, with SKIPPABLE or PER_CALL: whether the step reads that changed piece; a changed piece it does
                                         not read does not wake it (an `entry` of a layer section it never looks at).
    KINDS, RETIRED                       optional (WHOLE_MAP only): every live piece of these kinds that a computing run does not make again
                                         is removed (the step's own kinds, and the kinds it wrote once and writes no more).
    PARTS                                optional: the reads indexes (INDEXES kinds) whose pieces list the parts of keyed tables each room
                                         read (code_ran._parts_read()). With the code current and only parts moved, each with a reader there
                                         and none read loose by the last runs (store loose()), the run is no whole one: the moved parts come
                                         as (PART, name) changes, wakes() and compute() remake their readers only (moved_parts()).
"""
from __future__ import annotations

import argparse
import os
import sys
import time
from typing import Callable, NamedTuple

from bake.inputs import ingest as ingest_mod, input_view
from bake.shared import code_ran, piece_runner
from bake.shared.store import Encoded, Store, store_path

PER_CALL = "per call"
WHOLE_MAP = "whole map"
PART = "part"


class Step(NamedTuple):
    NAME: str
    INPUTS: tuple
    REACH: str
    all_calls: Callable
    compute: Callable
    makers: Callable
    export: Callable
    wakes: Callable | None = None
    reads_piece: Callable | None = None
    layout_fields: tuple = ()
    POOLED: bool = False
    SKIPPABLE: bool = False
    INDEXES: dict | None = None
    KINDS: tuple = ()
    RETIRED: tuple = ()
    field_outputs: tuple = ()
    input_fields: dict | None = None
    PARTS: tuple = ()


class Delta(NamedTuple):
    updates: dict
    removed: set


def run(T, store, map_path, readings_dir=None, project=None, say=print, ingest=True):
    """One run of transformer T: returns its counts (rooms, woken, computed, outputs changed, the export's own result)."""
    from bake.shared.common import PROJECT
    project = project or PROJECT
    t0 = time.time()
    with store.tx() as tx:
        got = (ingest_mod.ingest(tx, map_path, readings_dir, project, say=say) if ingest
               else input_view.current(tx, map_path, readings_dir, project))
        state = tx.step(T.NAME)
        with code_ran.step(T.NAME) as run:
            kept = code_ran.Kept.of(tx, T.NAME, state["code"])
            parts = moved_parts(T, tx, kept)
            fresh = kept.fresh() or parts is not None
            got.parts, got.whole = parts, not fresh
            calls = None
            if fresh and (T.REACH != WHOLE_MAP or getattr(T, "SKIPPABLE", False)):
                moved = read_changes(T, tx, state["seen"]) + [(PART, name) for name in parts or ()]
                if not moved:
                    calls, why = set(), "none (step skip: no input piece changed, code key equal)"
                elif getattr(T, "wakes", None):
                    calls = T.wakes(moved, tx, got)
                    why = "woken"
            if calls is None:
                calls = set(T.all_calls(got))
                if not getattr(T, "KINDS", ()):
                    calls.update(r[0] for r in tx.db.execute("SELECT DISTINCT call FROM made WHERE step=?", (T.NAME,)))
                why = "every call (%s)" % (WHOLE_MAP if T.REACH == WHOLE_MAP else "code new" if kept.new else "code changed: %s" % kept.why if not kept.current else kept.why)
            else:
                calls = set(calls)
            with code_ran.loose_parts() as loose:
                produced = compute(T, calls, tx, got) if calls else {}
            before = dict(tx.puts)
            if isinstance(produced, Delta):
                produced, old = produced
            else:
                if len(calls) > 256:
                    old = {(kind, key) for call, kind, key in tx.db.execute("SELECT call, kind, key FROM made WHERE step=?", (T.NAME,))
                           if call in calls}
                else:
                    old = {piece for call in calls for piece in tx.made(T.NAME, call)}
                if calls and T.REACH == WHOLE_MAP:
                    old.update((kind, key) for kind in getattr(T, "KINDS", ()) for key in tx.keys(kind))
            if calls:
                old.update((kind, key) for kind in getattr(T, "RETIRED", ()) for key in tx.keys(kind))
            tracked = getattr(T, "field_outputs", ())
            if len(produced) > 256:
                tx.warm_hashes({kind for kind, _ in produced})
            made_rows = []
            for (kind, key), value in sorted(produced.items()):
                if type(value) is Encoded:
                    tx.put_bytes(kind, key, value.data, T.NAME, fields=kind in tracked)
                else:
                    tx.put(kind, key, value, T.NAME, fields=kind in tracked)
                for call in T.makers(kind, key, value):
                    made_rows.append((T.NAME, call, kind, key))
            if made_rows:
                tx.db.executemany("INSERT OR IGNORE INTO made VALUES (?,?,?,?)", made_rows)
            for kind, key in sorted(old - set(produced)):
                tx.remove(kind, key, T.NAME, fields=kind in tracked)
                tx.unmake(T.NAME, kind, key)
            changed = sum(tx.puts[k] - before[k] for k in ("changed", "removed"))
            for kind, select in (getattr(T, "INDEXES", None) or {}).items():
                tx.refresh_index(kind, select, rebuild=not fresh)
            got.rebuild = not fresh
            held = tx.loose(T.NAME) if fresh else frozenset()
            if getattr(T, "PARTS", ()) and held is not None:
                tx.set_loose(T.NAME, held | loose)
            result = T.export(tx, got, say=say)
        tx.set_step(T.NAME, kept.settle(tx, run))
    rooms = got.room_count if got.room_count is not None else len(got.keys)
    counts = {"rooms": rooms, "woken": len(calls), "computed": len(produced), "changed": changed}
    say("%s: %s" % (T.NAME, kept.line(max(0, rooms - len(calls)) if fresh else 0, len(calls) if not fresh else 0)))
    say("%s: %d rooms in, %d calls %s, %d outputs computed, %d changed (%.1fs)" % (
        T.NAME, counts["rooms"], counts["woken"], why, counts["computed"], counts["changed"], time.time() - t0))
    return dict(counts, export=result)


def moved_parts(T, tx, kept):
    """The parts of keyed tables that moved since T's last run, when they alone moved, each has a reader in T.PARTS and none was read loose:
    the change set of the run. None: the run is a whole one (or fresh)."""
    indexes = getattr(T, "PARTS", ())
    if not indexes or not kept.parts:
        return None
    loose = tx.loose(T.NAME)
    if loose is None or not loose.isdisjoint(kept.parts):
        return None
    if any(not any(tx.readers(index, (part,)) for index in indexes) for part in kept.parts):
        return None
    return list(kept.parts)


def affected(T, tx, kind, key, seen):
    reads = getattr(T, "reads_piece", None)
    if reads and not reads(kind, key):
        return False
    if kind == "entry" and key.startswith(input_view.LAYOUT_ROOM):
        fields = getattr(T, "layout_fields", ())
    else:
        fields = (getattr(T, "input_fields", None) or {}).get(kind)
    return not fields or tx.affects(kind, key, seen, fields)


def read_changes(T, tx, seen):
    """The pieces of T.INPUTS changed since `seen` that T reads: all of them, or those T.reads_piece() takes."""
    moved = tx.changed(T.INPUTS, seen)
    return [(kind, key) for kind, key in moved if affected(T, tx, kind, key, seen)]


def compute(T, calls, tx, got):
    """T.compute() of `calls`: for a transformer that declares POOLED (its compute reads `got` only, never the store, and a call's outputs
    depend on that call alone: PER_CALL), in the bake's one pool (bake/shared/piece_runner.py parts(): forked workers, one part of the sorted calls
    each); the parent puts the outputs, sorted, as before."""
    if not getattr(T, "POOLED", False) or len(calls) < piece_runner.MIN_KEYS:
        return T.compute(calls, tx, got)
    out = {}
    for _, made in piece_runner.parts(T.NAME, calls, lambda part: T.compute(set(part), None, got)):
        out.update(made)
    return out


def arguments(description):
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("--map", default=None)
    parser.add_argument("--store", default=None, help="the piece store (default: store_path(), MUME_BAKE_STORE)")
    parser.add_argument("--readings", default=None, help="the stored room readings (default data/world/readings)")
    parser.add_argument("--no-ingest", action="store_true", help="read the inputs, put none: the bake's driver ingested them at its start "
                        "(bake/bake_store_driver.py begin; FEAT.517 F3: one ingest a bake)")
    return parser


def main(T, description, argv=None, extra=None, configure=None):
    if argv is None and os.environ.get("PYTHONHASHSEED") != "0":
        os.execve(sys.executable, [sys.executable] + sys.orig_argv[1:], dict(os.environ, PYTHONHASHSEED="0"))
    parser = arguments(description)
    if extra is not None:
        extra(parser)
    a = parser.parse_args(argv)
    from bake.shared import paths
    map_path = a.map or paths.map_path()
    if configure is not None:
        configure(a, map_path)
    store = Store(a.store or store_path())
    try:
        run(T, store, map_path, a.readings, ingest=not a.no_ingest)
    finally:
        store.close()
    return 0
