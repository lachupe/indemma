"""side_pieces.bin's format and its one reader in Python (FIX.800, facts.json row side_pieces.read).

The file (written by bake/side_pieces/side_frames.py encode()): 'Z' + zstd (or 'D' + deflate) of 'SIDP', a u32 header length, the header
JSON, then `count` records of RECORD, 21 bytes each, sorted by frame, storey and tile. x and y are u16 within a tile of the
header's `tile` units, z int16 / 100, yaw u16 / 65536 turns, w the footprint's diameter and h the height u16 / 100, rgb, and
the edge's index into the header's `edges`. When kit pieces are drawn the records are followed by the KTB1 kit batches
(bake/side_pieces/kit_batches.py encode()): every kit piece's MultiMesh pose, the only one the game uses. The game reads it in SidePieces (src/runtime/rooms/side_pieces.gd).

Every Python reader calls read() or read_header(); no tool parses the bytes itself (tests/test_fact_owners.py)."""
from __future__ import annotations

import json
import struct

import numpy as np

RECORD = np.dtype([("mesh", "u1"), ("role", "u1"), ("x", "<u2"), ("y", "<u2"), ("z", "<i2"), ("yaw", "<u2"), ("w", "<u2"),
                   ("h", "<u2"), ("rgb", "u1", 3), ("edge", "<u4")])


def _raw(path: str) -> bytes:
    with open(path, "rb") as handle:
        raw = handle.read()
    if raw[:1] == b"Z":
        from compression import zstd
        return zstd.decompress(raw[1:])
    if raw[:1] == b"D":
        import zlib
        return zlib.decompress(raw[1:])
    return raw


def _split(raw: bytes) -> tuple[dict, int]:
    size = struct.unpack_from("<I", raw, 4)[0]
    return json.loads(raw[8:8 + size]), 8 + size


def read_header(path: str) -> dict:
    """The header alone."""
    return _split(_raw(path))[0]


def read(path: str) -> tuple[dict, np.ndarray]:
    """(header, records): the records a read-only RECORD array of the header's `count`."""
    raw = _raw(path)
    head, start = _split(raw)
    return head, np.frombuffer(raw, RECORD, int(head.get("count", (len(raw) - start) // RECORD.itemsize)), start)


def read_with_kits(path: str) -> tuple[dict, np.ndarray, bytes]:
    raw = _raw(path)
    head, start = _split(raw)
    count = int(head.get("count", (len(raw) - start) // RECORD.itemsize))
    end = start + count * RECORD.itemsize
    return head, np.frombuffer(raw, RECORD, count, start), bytes(raw[end:])


def placed(head: dict, rec: np.ndarray) -> dict[str, np.ndarray]:
    """Per piece: frame (an index into the header's `frames`, 0 the world), storey, and x, y in units of that frame."""
    tile = float(head["tile"])
    n = len(rec)
    frame, storey = np.zeros(n, np.int32), np.zeros(n, np.int32)
    x, y = np.zeros(n), np.zeros(n)
    for row in head.get("tiles", []):
        tx, ty, first, count = int(row[0]), int(row[1]), int(row[2]), int(row[3])
        sl = slice(first, first + count)
        x[sl], y[sl] = tx * tile, ty * tile
        frame[sl] = int(row[4]) if len(row) > 4 else 0
        storey[sl] = int(row[5]) if len(row) > 5 else 0
    return {"frame": frame, "storey": storey, "x": x + rec["x"] / 65535.0 * tile, "y": y + rec["y"] / 65535.0 * tile}
