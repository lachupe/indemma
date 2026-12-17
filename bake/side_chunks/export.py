from __future__ import annotations

import argparse
import hashlib
import os
import struct
import sys

import numpy as np

from bake.side_chunks import kinds
from bake.shared.store import Store, store_path

STEP = "side_chunks_export"
MAGIC = b"SCHK"
VERSION = 1
INDEX = np.dtype([("frame", "<u4"), ("storey", "<i4"), ("x", "<i4"), ("y", "<i4"), ("offset", "<u8"), ("length", "<u4")])
INPUTS = (kinds.ROWS,)


def file_sha(path):
    sha = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            sha.update(block)
    return sha.hexdigest()


def write(path, blobs):
    keys = sorted(blobs, key=kinds.parse_key)
    frames = sorted({kinds.parse_key(key)[0] for key in keys})
    frame_of = {name: k for k, name in enumerate(frames)}
    head = [MAGIC, struct.pack("<II", VERSION, len(frames))]
    for name in frames:
        raw = name.encode()
        head.append(struct.pack("<H", len(raw)) + raw)
    head.append(struct.pack("<I", len(keys)))
    start = sum(len(part) for part in head) + len(keys) * INDEX.itemsize
    index = np.zeros(len(keys), INDEX)
    offset = start
    for k, key in enumerate(keys):
        frame, storey, x, y = kinds.parse_key(key)
        index[k] = (frame_of[frame], storey, x, y, offset, len(blobs[key]))
        offset += len(blobs[key])
    temporary = path + ".part"
    with open(temporary, "wb") as handle:
        handle.write(b"".join(head))
        handle.write(index.tobytes())
        for key in keys:
            handle.write(blobs[key])
    os.replace(temporary, path)
    return len(keys)


def read_index(path):
    with open(path, "rb") as handle:
        data = handle.read(8)
        if data[:4] != MAGIC or struct.unpack_from("<I", data, 4)[0] != VERSION:
            raise ValueError("%s is no side chunks file" % path)
        frames = []
        for _ in range(struct.unpack("<I", handle.read(4))[0]):
            size = struct.unpack("<H", handle.read(2))[0]
            frames.append(handle.read(size).decode())
        count = struct.unpack("<I", handle.read(4))[0]
        index = np.frombuffer(handle.read(count * INDEX.itemsize), INDEX, count)
    return frames, index


def read_chunk(path, frames, index, frame, storey, x, y):
    from compression import zstd
    match = np.flatnonzero((index["frame"] == frames.index(frame)) & (index["storey"] == storey) & (index["x"] == x) & (index["y"] == y))
    if not len(match):
        return None
    row = index[match[0]]
    with open(path, "rb") as handle:
        handle.seek(int(row["offset"]))
        return zstd.decompress(handle.read(int(row["length"])))


def run(store, out_folder, say=print):
    out = os.path.join(out_folder, kinds.OUT)
    with store.tx() as tx:
        held = tx.get(kinds.EXPORT, kinds.OUT)
        if not kinds.forced() and held and not tx.changed(INPUTS, held["seen"]) and os.path.isfile(out) and file_sha(out) == held["file"]:
            say("side chunks: %s is the pieces' file already" % out)
            return False
        count = write(out, tx.all_bytes(kinds.ROWS))
        tx.put(kinds.EXPORT, kinds.OUT, {"file": file_sha(out), "seen": tx.seq_now()}, STEP)
    say("side chunks: %d tiles, %.1f MB -> %s" % (count, os.path.getsize(out) / 1e6, out))
    return True


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.side_chunks.export",
                                     description="side_chunks.bin, the game's file of the side tiles' rows, indexed for single-tile reads (8ce).")
    parser.add_argument("out")
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    store = Store(args.store or store_path())
    try:
        run(store, args.out)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
