"""side_pieces.bin's format and its one reader in Python (FIX.800, facts.json row side_pieces.read).

The file (written by bake/side_pieces/side_frames.py encode()): 'Z' + zstd (or 'D' + deflate) of 'SIDP', a u32 header length, the header
JSON, then `count` records of RECORD, 23 bytes each, sorted by frame, storey and tile. x and y are u16 within a tile of the
header's `tile` units, mesh the u16 index into the header's `meshes`, z int16 / 100, yaw u16 / 65536 turns, w the footprint's diameter and h the height u16 / 100, rgb, the
edge's index into the header's `edges`, and the variant: the index of the model the piece draws in its mesh's family
(data/props/side_families.json; bake/side_pieces/side_variants.py chooses it). When kit pieces are drawn the records are followed by the KTB1 kit batches
(bake/side_pieces/kit_batches.py encode()): every kit piece's MultiMesh pose, the only one the game uses. The game reads it in SidePieces (src/runtime/rooms/side_pieces.gd).

Every Python reader calls read() or read_header(); no tool parses the bytes itself (tests/test_fact_owners.py)."""
from __future__ import annotations

import json
import struct

import numpy as np

SCHEMA = 4
RECORD = np.dtype([("variant", "u1"), ("role", "u1"), ("x", "<u2"), ("y", "<u2"), ("z", "<i2"), ("yaw", "<u2"), ("w", "<u2"),
                   ("h", "<u2"), ("rgb", "u1", 3), ("edge", "<u4"),
                   ("mesh", "<u2")])
NARROW_SCHEMA = 2
NARROW = np.dtype([("mesh", "u1"), ("role", "u1"), ("x", "<u2"), ("y", "<u2"), ("z", "<i2"), ("yaw", "<u2"), ("w", "<u2"),
                   ("h", "<u2"), ("rgb", "u1", 3), ("edge", "<u4"),
                   ("variant", "u1")])


class OldSidePieces(ValueError):
    """A side_pieces.bin of another schema than SCHEMA: baked before its record changed; rebake it."""


def _raw(path: str) -> bytes:
    with open(path, "rb") as handle:
        return unpack(handle.read())


def unpack(raw: bytes) -> bytes:
    """The file's bytes as encode() made them, its compression undone."""
    if raw[:1] == b"Z":
        from compression import zstd
        return zstd.decompress(raw[1:])
    if raw[:1] == b"D":
        import zlib
        return zlib.decompress(raw[1:])
    return raw


def recast(rec: np.ndarray, kind: np.dtype) -> np.ndarray:
    """The records `rec` as `kind` (RECORD or NARROW): the same fields, the mesh number wide or one byte."""
    if kind["mesh"].itemsize < rec.dtype["mesh"].itemsize and len(rec) and int(rec["mesh"].max()) > 255:
        raise ValueError("a mesh number over 255 does not fit a byte")
    out = np.zeros(len(rec), kind)
    for name in kind.names or ():
        out[name] = rec[name]
    return out


def width(head: dict) -> int:
    """How many bytes one record of the file with header `head` takes."""
    return (NARROW if head.get("schema") == NARROW_SCHEMA else RECORD).itemsize


def split(raw: bytes) -> tuple[dict, int]:
    size = struct.unpack_from("<I", raw, 4)[0]
    return json.loads(raw[8:8 + size]), 8 + size


def read_header(path: str) -> dict:
    """The header alone."""
    return split(_raw(path))[0]


def read(path: str) -> tuple[dict, np.ndarray]:
    """(header, records): the records a read-only RECORD array of the header's `count`. A world baked with
    the mesh in one byte (NARROW_SCHEMA) reads the same. Raises OldSidePieces on any other schema."""
    return of_bytes(_raw(path))


def of_bytes(raw: bytes) -> tuple[dict, np.ndarray]:
    """read() of the file's bytes."""
    raw = unpack(raw)
    head, start = split(raw)
    if head.get("schema") == NARROW_SCHEMA:
        rec = recast(np.frombuffer(raw, NARROW, int(head.get("count", (len(raw) - start) // NARROW.itemsize)), start), RECORD)
        rec.flags.writeable = False
        return head, rec
    if head.get("schema") != SCHEMA:
        raise OldSidePieces("side_pieces.bin of schema %r, not %d: baked before its record changed; rebake it" % (head.get("schema"), SCHEMA))
    return head, np.frombuffer(raw, RECORD, int(head.get("count", (len(raw) - start) // RECORD.itemsize)), start)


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
