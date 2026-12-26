from __future__ import annotations

import argparse
import hashlib
import os
import sys

from bake.room_tiles import kinds
from bake.shared.store import Store, store_path
from bake.tiles import pack

STEP = "room_tiles_export"
ASK_ID = {"": pack.NO_ROOM_ID}


def room_id(text):
    return ASK_ID[text] if text in ASK_ID else int(text)


INPUTS = (kinds.TILE, kinds.TILE_OF, kinds.FILE)


def file_sha(path):
    sha = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            sha.update(block)
    return sha.hexdigest()


def contents(tx):
    tile_rows, row_of = [], {}
    for key, value in sorted(tx.all_bytes(kinds.TILE).items()):
        size, packed = kinds.split(value)
        frame, storey, tx_, ty = kinds.parse_tile(key)
        row_of[key] = len(tile_rows)
        tile_rows.append((frame, storey, tx_, ty, packed, size))
    rooms = []
    for room, place in tx.all(kinds.TILE_OF).items():
        families = sum(kinds.FAMILY_BITS[name] for name in place["families"])
        asks = sorted((a[0], bool(a[1]), a[2], room_id(a[3]), room_id(a[4])) for a in place["asks"])
        rooms.append((int(room), row_of[place["tile"]], place["index"], families, bytes.fromhex(place["overlay"]), asks))
    stamps = dict(tx.get(kinds.FILE, "code") or {})
    stamps["dial"] = tx.get(kinds.FILE, "dial") or "0" * 64
    return stamps, tile_rows, rooms


def write_levels(path, data):
    if data is None or (os.path.isfile(path) and file_sha(path) == hashlib.sha256(data).hexdigest()):
        return
    with open(path + ".part", "wb") as handle:
        handle.write(data)
    os.replace(path + ".part", path)


def run(store, world, say=print):
    out = os.path.join(world, kinds.OUT)
    with store.tx() as tx:
        write_levels(os.path.join(world, kinds.LEVELS), tx.get_bytes(kinds.FILE, kinds.LEVELS_KEY))
        held = tx.get(kinds.EXPORT, kinds.OUT)
        if not kinds.forced() and held and "seen" in held and not tx.changed(INPUTS, held["seen"]) and os.path.isfile(out) and file_sha(out) == held["file"]:
            say("room tiles: %s is the pieces' file already" % out)
            return False
        stamps, tiles, rooms = contents(tx)
        pack.write_rooms_file(out, stamps, tiles, rooms)
        tx.put(kinds.EXPORT, kinds.OUT, {"file": file_sha(out), "seen": tx.seq_now()}, STEP)
    say("room tiles: %d rooms, %d tiles, %.1f MB -> %s" % (len(rooms), len(tiles), os.path.getsize(out) / 1e6, out))
    return True


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.room_tiles.export",
                                     description="room_tiles.bin, the game's file of the room tiles' pieces (8te).")
    parser.add_argument("world")
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    store = Store(args.store or store_path())
    try:
        run(store, args.world)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
