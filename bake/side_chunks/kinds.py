from __future__ import annotations

import hashlib
import os

from bake.shared import common, manifest

IN = "side_chunk.in"
ROWS = "side_chunk.rows"
FILE = "side_chunk.file"
EXPORT = "side_chunk.export"
OUT = "side_chunks.bin"
PIECES = "side_pieces.bin"
TILE = 64.0
CODE = ("bake/side_chunks/kinds.py", "bake/side_chunks/table.py", "bake/side_chunks/banks.py", "bake/side_chunks/rows.py",
        "bake/side_chunks/produce.py", "bake/side_pieces/side_pieces_file.py", "bake/shared/land_samples.py", "bake/shared/land_codecs.py")


def code_key(root=manifest.PROJECT):
    sha = hashlib.sha256()
    for rel in CODE:
        with open(os.path.join(root, rel), "rb") as handle:
            sha.update(rel.encode() + b"\0" + hashlib.sha256(handle.read()).digest())
    return sha.hexdigest()


def tile_key(frame, storey, x, y):
    return "%s|%d|%d|%d" % (frame, storey, x, y)


def parse_key(key):
    frame, storey, x, y = key.rsplit("|", 3)
    return frame, int(storey), int(x), int(y)


def forced():
    return common.env("MUME_BAKE_CALL_CACHE") == "off"
