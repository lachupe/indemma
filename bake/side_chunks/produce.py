from __future__ import annotations

import argparse
import os
import sys
import time

from compression import zstd

from bake.side_chunks import kinds, rows, table
from bake.shared.store import Store, store_path

STEP = "side_chunks"
BATCH = 256
LEVEL = 3


def inputs_key(world, code, land):
    return {"files": table.inputs_of(world, land), "code": code, "land": land.key()}


def plan(tx, stamps, code):
    held = tx.all(kinds.IN)
    made = set(tx.keys(kinds.ROWS))
    todo = [key for key, stamp in stamps.items() if kinds.forced() or held.get(key) != {"stamp": stamp, "code": code} or key not in made]
    gone = [key for key in held if key not in stamps]
    return sorted(todo), sorted(gone)


def run(world, store, say=print, land=None):
    began = time.time()
    code = kinds.code_key()
    land = table.Land(world) if land is None else land
    wanted = inputs_key(world, code, land)
    with store.tx() as tx:
        if not kinds.forced() and tx.get(kinds.FILE, "inputs") == wanted:
            say("side chunks: no input changed")
            return {"tiles": len(tx.keys(kinds.IN)), "computed": 0, "gone": 0, "seconds": time.time() - began}
    pieces = table.Table(os.path.join(world, kinds.PIECES))
    stamps = {tile.key(pieces.frames): pieces.stamp(tile, land) for tile in pieces.tiles.values()}
    by_key = {tile.key(pieces.frames): tile for tile in pieces.tiles.values()}
    todo, gone = plan(store.reader(), stamps, code)
    say("side chunks: %d tiles, %d to compute, %d gone (stamps in %.1f s)" % (len(stamps), len(todo), len(gone), time.time() - began))
    for start in range(0, len(todo), BATCH):
        made = [(key, zstd.compress(rows.make(pieces, by_key[key], land), LEVEL)) for key in todo[start:start + BATCH]]
        with store.tx() as tx:
            for key, blob in made:
                tx.put_bytes(kinds.ROWS, key, blob, STEP)
                tx.put(kinds.IN, key, {"stamp": stamps[key], "code": code}, STEP)
    with store.tx() as tx:
        for key in gone:
            tx.remove(kinds.IN, key, STEP)
            tx.remove(kinds.ROWS, key, STEP)
        tx.put(kinds.FILE, "inputs", wanted, STEP)
    seconds = time.time() - began
    say("side chunks: %d computed, %d gone in %.1f s" % (len(todo), len(gone), seconds))
    return {"tiles": len(stamps), "computed": len(todo), "gone": len(gone), "seconds": seconds}


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.side_chunks.produce",
                                     description="The side tiles' model-free rows per 64-unit tile, computed where a tile's stamp moved (8c).")
    parser.add_argument("world")
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    store = Store(args.store or store_path())
    try:
        run(args.world, store)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
