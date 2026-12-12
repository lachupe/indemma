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


def pieces_digest(tx):
    sha = hashlib.sha256()
    for kind in (kinds.TILE, kinds.TILE_OF, kinds.IN, kinds.FILE):
        for _, key, value in tx.hashes([kind]):
            sha.update(("%s\0%s\0" % (kind, key)).encode() + bytes(value or b""))
    return sha.hexdigest()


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
    held = tx.all(kinds.IN)
    families, asks, overlay = {}, {}, {}
    for key, value in held.items():
        room, family = key.split("|", 1)
        families[room] = families.get(room, 0) | kinds.FAMILY_BITS[family]
        overlay[room] = value["overlay"]
        for ask in value["asks"]:
            asks.setdefault(room, set()).add((ask[0], bool(ask[1]), ask[2], room_id(ask[3]), room_id(ask[4])))
    rooms = []
    for room, place in tx.all(kinds.TILE_OF).items():
        rooms.append((int(room), row_of[place["tile"]], place["index"], families[room], bytes.fromhex(overlay[room]),
                      sorted(asks.get(room, ()))))
    stamps = dict(tx.get(kinds.FILE, "code") or {})
    stamps["dial"] = tx.get(kinds.FILE, "dial") or "0" * 64
    return stamps, tile_rows, rooms


def run(store, world, say=print):
    out = os.path.join(world, kinds.OUT)
    with store.tx() as tx:
        digest = pieces_digest(tx)
        held = tx.get(kinds.EXPORT, kinds.OUT)
        if held and held["pieces"] == digest and os.path.isfile(out) and file_sha(out) == held["file"]:
            say("room tiles: %s is the pieces' file already" % out)
            return False
        stamps, tiles, rooms = contents(tx)
        pack.write_rooms_file(out, stamps, tiles, rooms)
        tx.put(kinds.EXPORT, kinds.OUT, {"file": file_sha(out), "pieces": digest}, STEP)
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
