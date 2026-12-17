from __future__ import annotations

from bake.shared import common

IN = "side_chunk.in"
ROWS = "side_chunk.rows"
EXPORT = "side_chunk.export"
CODE = "side_chunks.code"
OUT = "side_chunks.bin"
TILE = 64.0


def tile_key(frame, storey, x, y):
    return "%s|%d|%d|%d" % (frame, storey, x, y)


def parse_key(key):
    frame, storey, x, y = key.rsplit("|", 3)
    return frame, int(storey), int(x), int(y)


def forced():
    return common.env("MUME_BAKE_CALL_CACHE") == "off"
