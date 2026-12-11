from __future__ import annotations

import argparse
import hashlib
import os
import subprocess
import sys

from bake.layout import baked_layout, layout_rows, room_rows
from bake.shared import game_file
from bake.shared.common import PROJECT

NAME = "layout"
KINDS = baked_layout.KINDS
EXPORT = "baked_export"
OUT = "layout.var"
PRODUCER = "tools/found.gd"
VERBS = ("land", "layout")


class ProducerFailed(Exception):
    def __init__(self, code):
        super().__init__("the layout producer (%s) exited %d" % (PRODUCER, code))
        self.code = code


def producer(map_path, input_dir, out, emit, verb):
    return ["env", "MUME_WORLD_FINE=%s" % os.path.abspath(input_dir), "./run.sh", "--headless", "--no-header", "--script", PRODUCER, "--",
            "--map=%s" % map_path, "--emit=%s" % emit, "--out=%s" % os.path.abspath(out), verb]


def produce(map_path, input_dir, out, verb="land", scratch=None, project=PROJECT):
    from bake.shared import paths
    folder = os.path.join(scratch or paths.scratch(), "layout")
    os.makedirs(folder, exist_ok=True)
    emit = os.path.join(folder, "%d.emit" % os.getpid())
    if os.path.exists(emit):
        os.remove(emit)
    status = subprocess.call(producer(map_path, input_dir, out, emit, verb), cwd=project)
    try:
        if status != 0 or not os.path.isfile(emit):
            raise ProducerFailed(status or 1)
        return game_file.read_file(emit)
    finally:
        if os.path.exists(emit):
            os.remove(emit)


def put(store, state):
    pieces = baked_layout.split(state)
    with store.tx() as tx:
        for (kind, key), value in sorted(pieces.items()):
            tx.put(kind, key, value, NAME)
        for kind in KINDS:
            for key in tx.keys(kind):
                if (kind, key) not in pieces:
                    tx.remove(kind, key, NAME)
        counts = dict(tx.puts)
    return dict(counts, pieces=len(pieces))


def run_step(store, map_path, input_dir, out, verb="land", say=print, state=None):
    if state is None:
        state = produce(map_path, input_dir, out, verb)
    counts = put(store, state)
    say("layout: %d pieces of %d rooms; %d changed, %d the same, %d removed" % (
        counts["pieces"], len(state.get("room_ids", [])), counts["changed"], counts["same"], counts["removed"]))
    return counts


def export(store, out_dir, say=print):
    out = os.path.join(out_dir, OUT)
    with store.tx() as tx:
        state = baked_layout.read(tx)
        data = layout_rows.file_of(state)
        os.makedirs(out_dir, exist_ok=True)
        game_file.write_file(out, data)
        rows_out, rows = room_rows.write(state, out_dir)
        tx.put(EXPORT, OUT, {"file": hashlib.sha256(data).hexdigest(), "pieces": baked_layout.digest(tx)}, NAME)
        tx.put(EXPORT, room_rows.OUT, {"file": hashlib.sha256(rows).hexdigest(), "pieces": baked_layout.digest(tx)}, NAME)
    say("layout: the game's layout from the pieces -> %s (%d bytes), %s (%d bytes)" % (out, len(data), rows_out, len(rows)))
    return out


def exported(tx, world):
    return all(_exported(tx, world, name) for name in (OUT, room_rows.OUT))


def _exported(tx, world, name):
    held = tx.get(EXPORT, name)
    path = os.path.join(world, name)
    if held is None or not os.path.isfile(path) or held["pieces"] != baked_layout.digest(tx):
        return False
    sha = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            sha.update(block)
    return sha.hexdigest() == held["file"]


def pack(emit, out):
    from bake.shared.store import canon, load
    pieces = baked_layout.split(game_file.read_file(emit))
    state = baked_layout.join({name: load(canon(piece)) for name, piece in pieces.items()})
    room_rows.write(state, os.path.dirname(os.path.abspath(out)))
    return game_file.write_file(out, layout_rows.file_of(state))


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.layout.transform_layout",
                                     description="The baked layout: the found land producer's layout into the piece store, and the game's "
                                     "layout.var from the pieces (FEAT.586).")
    sub = parser.add_subparsers(dest="what", required=True)
    step = sub.add_parser("step", help="the producer on the bake folder's land, its layout put as pieces")
    step.add_argument("--map", default=None)
    step.add_argument("--in", dest="input_dir", required=True, help="the bake folder the layout is laid out on, read only")
    step.add_argument("--out", required=True, help="the folder the producer writes found_land.json and overlay.var into")
    step.add_argument("--verb", choices=VERBS, default="land", help="land: the placement answers too (found_land.json); layout: the layout alone")
    step.add_argument("--store", default=None)
    out = sub.add_parser("export", help="layout.var, the game's row file of the pieces (bake/layout/layout_rows.py), and room_rows.bin, into --out")
    out.add_argument("--out", required=True)
    out.add_argument("--store", default=None)
    packed = sub.add_parser("pack", help="a fixture: a producer's emitted layout as the game's layout.var, through the pieces' form, no store")
    packed.add_argument("emit")
    packed.add_argument("out")
    a = parser.parse_args(argv)
    if a.what == "pack":
        pack(a.emit, a.out)
        return 0
    from bake.shared import paths
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        if a.what == "step":
            run_step(store, a.map or paths.map_path(), a.input_dir, a.out, a.verb)
        else:
            export(store, a.out)
    except (ProducerFailed, baked_layout.NotALayout, game_file.NotDecoded, layout_rows.NotNative) as error:
        print("layout: %s; nothing put, no file written" % error, file=sys.stderr)
        return getattr(error, "code", 1)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
