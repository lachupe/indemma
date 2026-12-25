"""The side pieces of one tile as a piece of the bake store (FEAT.655, ADR 0415): what release step 8c reads in place of side_pieces.bin.

Kind `side_tile:rec`, keyed "frame|storey|x|y" (frame by name, "" the world), put by step 7s through its own in-process step `side_tile`
(put(): read-on-write, so an unchanged tile keeps its seq). A piece is self-contained: its records with mesh, role and edge numbered
within the piece and named in its header (with each edge's flags), the tile's kit batches, and on the world's storey 0 the fine land and
cuts under the tile with LAND_MARGIN round it. decode() is its one reader."""
from __future__ import annotations

import json
import math
import struct

import numpy as np

from bake.shared import land_samples
from bake.side_pieces import side_pieces_file

KIND = "side_tile:rec"
STEP = "side_tile"
MAGIC = b"STP1"
LAND_MARGIN = 10.0
RECORD = np.dtype([("mesh", "u1"), ("role", "u1"), ("x", "<u2"), ("y", "<u2"), ("z", "<i2"), ("yaw", "<u2"), ("w", "<u2"),
                   ("h", "<u2"), ("rgb", "u1", 3), ("edge", "<u4"),
                   ("variant", "u1")])
FINE = np.dtype("<f2")
ROLE_MASK = 0x7F
CLOSES_BIT = 0x80


def tile_key(frame, storey, x, y):
    return "%s|%d|%d|%d" % (frame, storey, x, y)


def parse_key(key):
    frame, storey, x, y = key.rsplit("|", 3)
    return frame, int(storey), int(x), int(y)


def _kit_blocks(data, rows):
    if not data:
        return None
    count = struct.unpack_from("<I", data, 4)[0]
    if data[:4] != b"KTB1" or count != rows:
        raise ValueError("side pieces: the kit batches do not match the tiles")
    base = 8 + rows * 4
    ends = np.frombuffer(data, "<u4", rows, 8)
    out, start = [], base
    for end in ends:
        out.append(data[start:base + int(end)])
        start = base + int(end)
    return out


def window(box, shape, x, y, size):
    rows, columns = shape
    west, top = box["west"], box["north"]
    east0 = (x * size - LAND_MARGIN) / land_samples.CELL
    east1 = ((x + 1) * size + LAND_MARGIN) / land_samples.CELL
    north0 = (y * size - LAND_MARGIN) / land_samples.CELL
    north1 = ((y + 1) * size + LAND_MARGIN) / land_samples.CELL
    i0 = max(0, math.floor((east0 - (west - 0.5)) * land_samples.PER - 0.5))
    i1 = min(columns, math.floor((east1 - (west - 0.5)) * land_samples.PER - 0.5) + 2)
    j0 = max(0, math.floor(((top + 0.5) - north1) * land_samples.PER - 0.5))
    j1 = min(rows, math.floor(((top + 0.5) - north0) * land_samples.PER - 0.5) + 2)
    return i0, max(i0, i1), j0, max(j0, j1)


class Land:
    def __init__(self, box, fine, cuts):
        self.box = {k: box[k] for k in ("west", "east", "north", "south")}
        rows = (self.box["north"] - self.box["south"] + 1) * land_samples.PER
        columns = (self.box["east"] - self.box["west"] + 1) * land_samples.PER
        self.fine = np.asarray(fine).astype(FINE).reshape(rows, columns)
        self.cuts = cuts

    @classmethod
    def of_folder(cls, folder):
        return cls(folder.meta["box"], folder.fine, land_samples.load_cuts(folder))

    def part(self, x, y, size):
        i0, i1, j0, j1 = window(self.box, self.fine.shape, x, y, size)
        head = {"box": self.box, "shape": list(self.fine.shape), "window": [i0, i1, j0, j1], "cuts": self.cuts is not None}
        body = np.ascontiguousarray(self.fine[j0:j1, i0:i1]).tobytes()
        if self.cuts is not None:
            body += np.ascontiguousarray(self.cuts[j0:j1, i0:i1]).astype(np.uint8).tobytes()
        return head, body


def encode(frame, storey, x, y, size, meshes, roles, edges, flags, rec, kits, land):
    used_meshes, mesh_at = np.unique(rec["mesh"], return_inverse=True)
    plain_roles = rec["role"] & ROLE_MASK
    used_roles, role_at = np.unique(plain_roles, return_inverse=True)
    used_edges, edge_at = np.unique(rec["edge"], return_inverse=True)
    if len(used_meshes) > 256:
        raise ValueError("side tile %s|%d|%d|%d: %d meshes, a tile's own mesh number is a byte" % (frame, storey, x, y, len(used_meshes)))
    out = np.zeros(len(rec), RECORD)
    for name in RECORD.names or ():
        out[name] = rec[name] if name != "mesh" else mesh_at
    out["role"] = role_at.astype(np.uint8) | (rec["role"] & CLOSES_BIT)
    out["edge"] = edge_at
    land_head, land_body = (None, b"") if land is None else land.part(x, y, size)
    head = {"frame": frame, "storey": storey, "x": x, "y": y, "tile": size, "count": len(out), "kits": len(kits),
            "meshes": [meshes[int(k)] for k in used_meshes], "roles": [roles[int(k)] for k in used_roles],
            "edges": [[edges[int(k)], int(flags[int(k)])] for k in used_edges], "land": land_head}
    text = json.dumps(head, sort_keys=True, separators=(",", ":")).encode()
    return MAGIC + struct.pack("<I", len(text)) + text + out.tobytes() + kits + land_body


def decode(data):
    if data[:4] != MAGIC:
        raise ValueError("not a side tile piece")
    size = struct.unpack_from("<I", data, 4)[0]
    head = json.loads(data[8:8 + size])
    at = 8 + size
    count = int(head["count"])
    rec = np.frombuffer(data, RECORD, count, at)
    at += count * RECORD.itemsize
    kits = bytes(data[at:at + int(head["kits"])])
    at += int(head["kits"])
    land = head["land"]
    fine = cuts = None
    if land is not None:
        i0, i1, j0, j1 = land["window"]
        shape = (j1 - j0, i1 - i0)
        n = shape[0] * shape[1]
        fine = np.frombuffer(data, FINE, n, at).reshape(shape)
        at += n * FINE.itemsize
        if land["cuts"]:
            cuts = np.frombuffer(data, np.uint8, n, at).reshape(shape)
    return head, rec, kits, fine, cuts


def pieces_of(data, land):
    raw = side_pieces_file.unpack(data)
    head, rec = side_pieces_file.of_bytes(raw)
    start = side_pieces_file.split(raw)[1]
    count = len(rec)
    tiles = head.get("tiles", [])
    blocks = _kit_blocks(bytes(raw[start + count * side_pieces_file.RECORD.itemsize:]), len(tiles))
    frames = list(head.get("frames", [""]))
    flags = np.asarray(head["side_index"]["flags"], np.uint8)
    size = float(head["tile"])
    out = {}
    for i, row in enumerate(tiles):
        x, y, first, n = int(row[0]), int(row[1]), int(row[2]), int(row[3])
        frame, storey = (int(row[4]), int(row[5])) if len(row) > 5 else (0, 0)
        world = frame == 0 and storey == 0
        out[tile_key(frames[frame], storey, x, y)] = encode(frames[frame], storey, x, y, size, head["meshes"], head["roles"], head["edges"],
                                                             flags, rec[first:first + n], blocks[i] if blocks else b"",
                                                             land if world else None)
    return out


def put(store, data, land):
    from bake.shared.dirty import Dirty
    pieces = pieces_of(data, land)
    d = Dirty(STEP, [], store=store)
    try:
        for key, data in pieces.items():
            d.put(KIND, key, data)
        for key in set(d.held(KIND)) - set(pieces):
            d.remove(KIND, key)
        d.done()
    finally:
        d.close()
    return len(pieces)
