from __future__ import annotations

import argparse
import sys
import time

from compression import zstd

from bake.shared.dirty import Dirty
from bake.shared.store import Store, canon, store_path
from bake.side_chunks import kinds, rows, table
from bake.side_pieces import tile_pieces

STEP = "side_chunks"
BATCH = 256
LEVEL = 3
AROUND = tuple((dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1))


def around(keys):
    out = set()
    for key in keys:
        frame, storey, x, y = kinds.parse_key(key)
        out.update(kinds.tile_key(frame, storey, x + dx, y + dy) for dx, dy in AROUND)
    return out


def woken(d):
    if kinds.forced() or d.all:
        return None
    return around(d.keys(tile_pieces.KIND))


def read(d, wake):
    if wake is None:
        return d.all_bytes(tile_pieces.KIND)
    out = {}
    for key in sorted(around(wake)):
        data = d.get_bytes(tile_pieces.KIND, key)
        if data is not None:
            out[key] = data
    return out


def run(store, say=print):
    began = time.time()
    d = Dirty(STEP, [tile_pieces.KIND], store=store, own_line=True)
    try:
        if d.skip and not kinds.forced():
            say("side chunks: no side tile changed")
            return {"tiles": len(d.held(kinds.IN)), "computed": 0, "gone": 0, "seconds": time.time() - began}
        wake = woken(d)
        pieces = table.Table(read(d, wake))
        live = pieces.by_key
        candidates = sorted(live if wake is None else wake & set(live))
        whole = wake is None
        done = d.resumed(kinds.ROWS) if d.all else set()
        stamps = {key: pieces.stamp(live[key]) for key in candidates if key not in done}
        todo = [key for key, stamp in stamps.items()
                if whole or d.get_bytes(kinds.IN, key) != canon({"stamp": stamp}) or d.get_bytes(kinds.ROWS, key) is None]
        held = d.held(kinds.IN)
        gone = sorted(key for key in held if key not in live) if whole else sorted(key for key in (wake or ()) & set(held) if key not in live)
        say("side chunks: %d tiles read, %d to compute, %d gone" % (len(live), len(todo), len(gone)))
        for start in range(0, len(todo), BATCH):
            for key in todo[start:start + BATCH]:
                d.put(kinds.ROWS, key, zstd.compress(rows.make(pieces, live[key]), LEVEL))
                d.put(kinds.IN, key, {"stamp": stamps[key]})
            d.checkpoint(0)
        for key in gone:
            d.remove(kinds.IN, key)
            d.remove(kinds.ROWS, key)
        d.done()
    finally:
        d.close()
    seconds = time.time() - began
    say("side chunks: %d computed, %d gone in %.1f s" % (len(todo), len(gone), seconds))
    return {"tiles": len(live), "computed": len(todo), "gone": len(gone), "seconds": seconds}


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.side_chunks.produce",
                                     description="The side tiles' model-free rows per 64-unit tile from the side tile pieces 7s put, computed where a "
                                                 "tile's stamp moved (8c).")
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    store = Store(args.store or store_path())
    try:
        run(store)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
