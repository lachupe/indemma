from __future__ import annotations

import argparse
import hashlib
import os
import sys

from bake.floor_pictures import file, kinds, picture
from bake.shared.store import Store, store_path

STEP = "floor_pictures_export"
INPUTS = (kinds.PICTURE,)


def file_sha(path):
    sha = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            sha.update(block)
    return sha.hexdigest()


def contents(tx):
    layout = kinds.layout()
    rows, blobs = [], []
    for digest, piece in sorted(tx.all_bytes(kinds.PICTURE).items()):
        meta, frame = picture.unpack(piece)
        slots = [(kind, tuple(colour)) for kind, colour in meta["slots"]]
        rows.append((bytes.fromhex(digest)[:layout["digest_bytes"]], meta["width"], meta["height"], meta["flags"], meta["mips"], slots))
        blobs.append(frame)
    return rows, blobs


def run(store, world, say=print):
    out = os.path.join(world, kinds.OUT)
    with store.tx() as tx:
        held = tx.get(kinds.EXPORT, kinds.OUT)
        code = kinds.code_key(kinds.export_stamp())
        if not kinds.forced() and held and held.get("code") == code and "seen" in held and not tx.changed(INPUTS, held["seen"]) and os.path.isfile(out) and file_sha(out) == held["file"]:
            say("floor pictures: %s is the rows' file already" % out)
            return False
        rows, blobs = contents(tx)
        data = file.pack_file(rows, blobs)
        with open(out, "wb") as handle:
            handle.write(data)
        tx.put(kinds.EXPORT, kinds.OUT, {"file": file_sha(out), "code": code, "seen": tx.seq_now()}, STEP)
    say("floor pictures: %d rows, %d with a picture, %.2f MB -> %s" % (len(rows), sum(1 for row in rows if row[3]), len(data) / 1e6, out))
    return True


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.floor_pictures.export",
                                     description="floor_pictures.bin, the game's file of the floor pictures (8ue).")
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
