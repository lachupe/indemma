"""Transformer `edges` (FEAT.516, ADR 0257; option A, ADR 0256): the edge step's table (borders design §1/§7) as pieces of the store, and
the one writer of the step's edges.json.gz, the export.

    python3 -m bake.transform_edges --map=M [--out=FILE] [--people=FILE] [--report=FILE] [--store=P] [--readings=DIR]

prepare() (outside the store's transaction, D4): the producer, bake/steps/bake_edges.gd, through tools/godot_slot.sh, headless, the whole
map as today (D1: EdgeWays, EdgeTable.build(), KitFace, FrameGeometry, WaySides untouched), writes the table to a scratch file this step
names (`--emit`); it reads no piece and no SQLite and reports no hash (D3). Its exit is passed on: 1 a rule failed or the map did not load,
75 no Godot slot came; then nothing is put and no file written. compute(): the table split into pieces (bake/edge_pieces.py), one call
`map`, REACH whole map: the driver puts them read-on-write and removes the pieces this run did not produce, so the journal names exactly
the edges, doors, side rows, frames ... that changed. export(): join + gz to --out, byte-equal to the producer's own encoding.
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

from bake import edge_pieces, godot_variant
from bake.common import PROJECT
from bake.transform import WHOLE_MAP

NAME = "edges"
REACH = WHOLE_MAP
INPUTS = ()      # the producer reads the map and the overlays itself (D3); the step computes the whole map every run (D1)
OUTPUT = "edge"
CALL = "map"
OUT = os.path.join(PROJECT, "data", "world", "edges.json.gz")
PRODUCER = "bake/steps/bake_edges.gd"


class ProducerFailed(Exception):
    """The producer's exit (1 a rule failed or no map, 2 usage, 75 no Godot slot): the step stops with it, nothing is put."""

    def __init__(self, code):
        super().__init__("the edge producer exited %d" % code)
        self.code = code


def code():
    from bake import manifest
    return manifest.code_key("bake.transform_edges", stop=manifest.CODE_STOP["edges"])


def all_calls(got):
    return {CALL}


def makers(kind, key, value):
    return (CALL,)


def emit_path():
    """The producer's scratch file of this run (never data/world: no default path, D3)."""
    from bake import paths
    folder = os.path.join(paths.scratch(), "edge_emit")
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, "%d.json.gz" % os.getpid())


def producer(map_path, emit, options):
    """The producer's command (run from the checkout): the edge step's Godot script, through a Godot slot."""
    cmd = ["tools/godot_slot.sh", "./run.sh", "--headless", "--script", PRODUCER, "--", "--map=%s" % map_path, "--emit=%s" % emit]
    for name in ("people", "report", "overlay"):
        if options.get(name):
            cmd.append("--%s=%s" % (name, options[name]))
    return cmd


def prepare(map_path, project, options, say=print):
    """The producer's table, made before the transaction (D4). `options["emit_from"]`: an emit made before (tools/edges_proof.py only:
    the run-order proof reuses emits instead of starting Godot again). Returns the emit's path; raises ProducerFailed."""
    if options.get("emit_from"):
        return options["emit_from"]
    emit = options.get("emit") or emit_path()
    if os.path.exists(emit):
        os.remove(emit)
    status = subprocess.call(producer(map_path, emit, options), cwd=PROJECT)
    if status != 0 or not os.path.isfile(emit):
        if os.path.exists(emit):
            os.remove(emit)
        raise ProducerFailed(status or 1)
    return emit


class NotTheEmit(ValueError):
    """join(split(emit)) is not the emit's bytes: the pieces would not give back what the producer made (the step stops)."""


def compute(calls, tx, got):
    """The table's pieces (edge_pieces.split()); an id with no room key raises edge_pieces.NoRoomKey (D5: the step stops). The export
    checks itself every run (FABLE-REVIEW-S2 S3): the pieces joined again must be the emit's JSON bytes, else NotTheEmit."""
    with open(got.prepared, "rb") as handle:
        data = edge_pieces.ungz(handle.read())
    pieces = edge_pieces.split(json.loads(data), got.keys)
    if edge_pieces.join(pieces, got.keys) != data:
        raise NotTheEmit("edges: join(split(emit)) differs from the producer's emit %s" % got.prepared)
    return pieces


def pieces(tx):
    return {(kind, key): value for kind in edge_pieces.KINDS for key, value in tx.all(kind).items()}


def write(data, out):
    """edges.json.gz of the edge step: the ONE writer (tests/test_transform_edges.py forbids any other), and its binary twin edges.var
    (bake/godot_variant.py, the twins' one writer)."""
    folder = os.path.dirname(os.path.abspath(out))
    os.makedirs(folder, exist_ok=True)
    if os.path.islink(out):
        os.unlink(out)
    temporary = out + ".part"
    with open(temporary, "wb") as handle:
        handle.write(data)
    os.replace(temporary, out)
    godot_variant.write_twin(out)       # edges.var, the table the game reads (FEAT.519)


def export(tx, got, out, say=print):
    held = pieces(tx)
    write(edge_pieces.gz(edge_pieces.join(held, got.keys)), out)
    moved = dict(tx.db.execute("SELECT new_hash IS NULL, count(*) FROM journal WHERE seq=? AND by=? GROUP BY 1", (tx.seq, NAME)).fetchall())
    say("edges: %d pieces, %d changed, %d removed" % (len(held), moved.get(0, 0), moved.get(1, 0)))
    return len(held)


def main(argv=None):
    parser = argparse.ArgumentParser(description="The edge table (every side of every room one edge) on the piece store: edges.json.gz.")
    parser.add_argument("--map", default=None)
    parser.add_argument("--out", default=OUT)
    parser.add_argument("--people", default=None, help="the people step's record (default: the producer's, data/world/people.json)")
    parser.add_argument("--report", default=None, help="the producer's report file")
    parser.add_argument("--store", default=None, help="the piece store (default: store_path(), MUME_BAKE_STORE)")
    parser.add_argument("--readings", default=None, help="the stored room readings (default data/world/readings)")
    a = parser.parse_args(argv)
    from bake import paths, transform
    from bake.store import Store, store_path
    map_path = a.map or paths.map_path()
    emit = emit_path()
    store = Store(a.store or store_path())
    try:
        transform.run(sys.modules[__name__], store, map_path, a.out, a.readings,
                      options={"people": a.people, "report": a.report, "emit": emit})
    except ProducerFailed as failed:
        print("edges: %s; nothing put, no file written" % failed, file=sys.stderr)
        return failed.code
    except (edge_pieces.NoRoomKey, NotTheEmit) as error:
        print("edges: %s; nothing put, no file written" % error, file=sys.stderr)
        return 1
    finally:
        store.close()
        if os.path.exists(emit):
            os.remove(emit)
    return 0


if __name__ == "__main__":
    sys.exit(main())
