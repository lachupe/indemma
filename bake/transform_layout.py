from __future__ import annotations

import argparse
import hashlib
import os
import subprocess
import sys

from bake import baked_layout, godot_variant, layout_rows
from bake.common import PROJECT

NAME = "layout"
INPUTS = ()
KINDS = baked_layout.KINDS
EXPORT = "baked_export"
OUT = "layout.var"
PRODUCER = "tools/found.gd"
VERBS = ("land", "layout")


class ProducerFailed(Exception):
    def __init__(self, code):
        super().__init__("the layout producer (%s) exited %d" % (PRODUCER, code))
        self.code = code


def producer(map_path, world, emit, verb):
    return ["env", "MUME_WORLD_FINE=%s" % os.path.abspath(world), "./run.sh", "--headless", "--no-header", "--script", PRODUCER, "--",
            "--map=%s" % map_path, "--emit=%s" % emit, verb]


def produce(map_path, world, verb="land", scratch=None, project=PROJECT):
    from bake import paths
    folder = os.path.join(scratch or paths.scratch(), "layout")
    os.makedirs(folder, exist_ok=True)
    emit = os.path.join(folder, "%d.emit" % os.getpid())
    if os.path.exists(emit):
        os.remove(emit)
    status = subprocess.call(producer(map_path, world, emit, verb), cwd=project)
    try:
        if status != 0 or not os.path.isfile(emit):
            raise ProducerFailed(status or 1)
        return godot_variant.read_file(emit)
    finally:
        if os.path.exists(emit):
            os.remove(emit)


def put(store, state):
    from bake.dirty import Dirty
    d = Dirty(NAME, INPUTS, store=store)
    pieces = baked_layout.split(state)
    for (kind, key), value in pieces.items():
        d.put(kind, key, value)
    for kind in KINDS:
        for key in d.held(kind):
            if (kind, key) not in pieces:
                d.remove(kind, key)
    return dict(d.done(), pieces=len(pieces))


def run_step(store, map_path, world, verb="land", say=print, state=None):
    if state is None:
        state = produce(map_path, world, verb)
    counts = put(store, state)
    say("layout: %d pieces of %d rooms; %d changed, %d the same, %d removed" % (
        counts["pieces"], len(state.get("room_ids", [])), counts["changed"], counts["same"], counts["removed"]))
    return counts


def export(store, world, say=print):
    out = os.path.join(world, OUT)
    with store.tx() as tx:
        data = godot_variant.file_bytes(baked_layout.read(tx))
        os.makedirs(world, exist_ok=True)
        temporary = out + ".part"
        with open(temporary, "wb") as handle:
            handle.write(data)
        os.replace(temporary, out)
        tx.put(EXPORT, OUT, {"file": hashlib.sha256(data).hexdigest(), "pieces": baked_layout.digest(tx)}, NAME)
    say("layout: the game's layout from the pieces -> %s (%d bytes)" % (out, len(data)))
    return out


def rows(store, out, say=print):
    with store.tx() as tx:
        data = layout_rows.file_of(baked_layout.read(tx))
    temporary = out + ".part"
    with open(temporary, "wb") as handle:
        handle.write(data)
    os.replace(temporary, out)
    say("layout: the pieces as the game's row file -> %s (%d bytes)" % (out, len(data)))
    return out


def exported(tx, world):
    held = tx.get(EXPORT, OUT)
    path = os.path.join(world, OUT)
    if held is None or not os.path.isfile(path) or held["pieces"] != baked_layout.digest(tx):
        return False
    sha = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            sha.update(block)
    return sha.hexdigest() == held["file"]


def pack(emit, out):
    state = baked_layout.join(baked_layout.split(godot_variant.read_file(emit)))
    return godot_variant.write_file(out, state)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.transform_layout",
                                     description="The baked layout: the found land producer's layout into the piece store, and the game's "
                                     "layout.var from the pieces (FEAT.586).")
    sub = parser.add_subparsers(dest="what", required=True)
    step = sub.add_parser("step", help="the producer on the bake folder's land, its layout put as pieces")
    step.add_argument("--map", default=None)
    step.add_argument("--world", required=True, help="the bake folder the layout is laid out on")
    step.add_argument("--verb", choices=VERBS, default="land", help="land: the placement answers too (found_land.json); layout: the layout alone")
    step.add_argument("--store", default=None)
    out = sub.add_parser("export", help="layout.var of the pieces, into the bake folder")
    out.add_argument("--world", required=True)
    out.add_argument("--store", default=None)
    rowed = sub.add_parser("rows", help="the pieces as the game's row file (bake/layout_rows.py), written to a file of its own")
    rowed.add_argument("--out", required=True)
    rowed.add_argument("--store", default=None)
    packed = sub.add_parser("pack", help="a fixture: a producer's emitted layout as layout.var, through the pieces' form, no store")
    packed.add_argument("emit")
    packed.add_argument("out")
    a = parser.parse_args(argv)
    if a.what == "pack":
        pack(a.emit, a.out)
        return 0
    from bake import paths
    from bake.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        if a.what == "step":
            run_step(store, a.map or paths.map_path(), a.world, a.verb)
        elif a.what == "rows":
            rows(store, a.out)
        else:
            export(store, a.world)
    except (ProducerFailed, baked_layout.NotALayout, godot_variant.NotDecoded, layout_rows.NotNative) as error:
        print("layout: %s; nothing put, no file written" % error, file=sys.stderr)
        return getattr(error, "code", 1)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
