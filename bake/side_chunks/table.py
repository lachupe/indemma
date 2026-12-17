from __future__ import annotations

import hashlib
import math
import os
import struct
import zlib

import numpy as np

from bake.shared import land_samples
from bake.shared.world_io import as_folder
from bake.side_chunks import kinds
from bake.side_pieces import side_pieces_file

CLOSED = 1
CLOSES_BIT = 0x80
ROLE_MASK = 0x7F
BANK = "mound"
OPENING_ROLES = ("frame", "lintel", "ford", "mouth", "kit_door", "kit_mouth")
COURSE_ROLES = ("core", "hero", "cover", "small", "filler", "enclosure", "join")
LAND_MARGIN = 10.0
BANK_REACH = 5.0
NORMAL = np.dtype([("mesh", "<u4"), ("role", "<u4"), ("closes", "u1"), ("x", "<u2"), ("y", "<u2"), ("z", "<i2"), ("yaw", "<u2"),
                   ("w", "<u2"), ("h", "<u2"), ("rgb", "u1", 3), ("edge", "<u8")])
PLACE = np.dtype([("role", "<u4"), ("x", "<u2"), ("y", "<u2")])


def _crc(names):
    return np.asarray([zlib.crc32(str(name).encode()) for name in names], np.uint32)


class Tile:
    __slots__ = ("frame", "storey", "x", "y", "first", "count", "ends", "banks", "kits", "row")

    def key(self, frames):
        return kinds.tile_key(frames[self.frame], self.storey, self.x, self.y)

    def records(self):
        return range(self.first, self.first + self.count)


class Table:
    def __init__(self, path):
        head, rec, kit_data = side_pieces_file.read_with_kits(path)
        self.head, self.rec = head, rec
        self.size = float(head.get("tile", kinds.TILE))
        self.meshes = list(head["meshes"])
        self.roles = list(head["roles"])
        self.edges = list(head["edges"])
        self.edge_index = {key: k for k, key in enumerate(self.edges)}
        self.frames = list(head.get("frames", [""]))
        index = head["side_index"]
        self.flags = np.asarray(index["flags"], np.uint8)
        rows = head.get("tiles", [])
        indexed = "tile_ends" in index or "tile_banks" in index
        kit_ranges = _kit_ranges(kit_data, len(rows))
        self.kit_data = kit_data
        self.tiles = {}
        for i, row in enumerate(rows):
            tile = Tile()
            tile.x, tile.y, tile.first, tile.count = int(row[0]), int(row[1]), int(row[2]), int(row[3])
            tile.frame = int(row[4]) if len(row) > 5 else 0
            tile.storey = int(row[5]) if len(row) > 5 else 0
            tile.ends = [int(v) for v in index["tile_ends"][i]] if indexed else None
            tile.banks = [int(v) for v in index["tile_banks"][i]] if indexed else None
            tile.kits = kit_ranges[i] if kit_ranges else None
            tile.row = i
            self.tiles[(tile.frame, tile.storey, tile.x, tile.y)] = tile
        self.mesh_of = np.asarray(self.meshes, object)[rec["mesh"]] if len(rec) else np.asarray([], object)
        self.role_of = rec["role"] & ROLE_MASK
        self.bank_mesh = self.meshes.index(BANK) if BANK in self.meshes else -1
        self.opening = np.isin(np.arange(len(self.roles)), [k for k, r in enumerate(self.roles) if r in OPENING_ROLES])
        self.course = np.isin(np.arange(len(self.roles)), [k for k, r in enumerate(self.roles) if r in COURSE_ROLES])
        self._normal = None

    def neighbour(self, tile, dx, dy):
        return self.tiles.get((tile.frame, tile.storey, tile.x + dx, tile.y + dy))

    def closed(self, edge):
        return bool(self.flags[edge] & CLOSED)

    def kit_block(self, tile):
        if tile.kits is None:
            return b""
        return self.kit_data[tile.kits[0]:tile.kits[1]]

    def bank_records(self, tile):
        if tile.banks is not None:
            return [tile.first + offset for offset in tile.banks]
        return [at for at in tile.records() if int(self.rec["mesh"][at]) == self.bank_mesh]

    def reaching_banks(self, tile, other):
        at = np.asarray(self.bank_records(other), np.int64)
        if not len(at):
            return at
        size = self.size
        x = other.x * size + self.rec["x"][at].astype(np.float64) / 65535.0 * size
        y = other.y * size + self.rec["y"][at].astype(np.float64) / 65535.0 * size
        lx = (x - tile.x * size).astype(np.float32)
        lz = (-(y - tile.y * size)).astype(np.float32)
        inside = ~((lx < -BANK_REACH) | (lx > size + BANK_REACH) | (lz > BANK_REACH) | (lz < -size - BANK_REACH))
        return at[inside]

    def normal(self):
        if self._normal is None:
            rec = self.rec
            out = np.zeros(len(rec), NORMAL)
            out["mesh"] = _crc(self.meshes)[rec["mesh"]] if len(rec) else 0
            out["role"] = _crc(self.roles)[self.role_of] if len(rec) else 0
            out["closes"] = rec["role"] >> 7
            for field in ("x", "y", "z", "yaw", "w", "h", "rgb"):
                out[field] = rec[field]
            digests = np.asarray([int.from_bytes(hashlib.blake2b(("%s|%d" % (key, int(flag))).encode(), digest_size=8).digest(), "little")
                                  for key, flag in zip(self.edges, self.flags)], np.uint64)
            out["edge"] = digests[rec["edge"]] if len(rec) else 0
            self._normal = out
        return self._normal

    def stamp(self, tile, land):
        normal = self.normal()
        sha = hashlib.sha256()
        own = slice(tile.first, tile.first + tile.count)
        sha.update(normal[own].tobytes())
        sha.update(self.kit_block(tile))
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                other = self.neighbour(tile, dx, dy)
                if other is None or (dx == 0 and dy == 0):
                    continue
                part = slice(other.first, other.first + other.count)
                roles = self.role_of[part]
                openings = np.flatnonzero(self.opening[roles]) + other.first
                places = np.zeros(len(openings), PLACE)
                places["role"] = normal["role"][openings]
                places["x"], places["y"] = self.rec["x"][openings], self.rec["y"][openings]
                banks = self.reaching_banks(tile, other)
                sha.update(struct.pack("<iiII", dx, dy, len(openings), len(banks)))
                sha.update(places.tobytes())
                sha.update(normal[banks].tobytes())
        if tile.frame == 0 and tile.storey == 0 and land is not None:
            sha.update(land.region(tile, self.size))
        return sha.hexdigest()


def _kit_ranges(data, rows):
    if not data:
        return None
    count = struct.unpack_from("<I", data, 4)[0]
    if data[:4] != b"KTB1" or count != rows:
        raise ValueError("side pieces: the kit batches do not match the tiles")
    base = 8 + rows * 4
    ends = np.frombuffer(data, "<u4", rows, 8)
    out, start = [], base
    for end in ends:
        out.append((start, base + int(end)))
        start = base + int(end)
    return out


class Land:
    def __init__(self, world):
        folder = as_folder(world)
        self.box = folder.meta["box"]
        rows = (self.box["north"] - self.box["south"] + 1) * land_samples.PER
        columns = (self.box["east"] - self.box["west"] + 1) * land_samples.PER
        self.fine = np.asarray(folder.fine).reshape(rows, columns)
        self.cuts = land_samples.load_cuts(folder)
        cuts = folder.meta.get("surface", {}).get("cuts")
        self.files = [folder.meta["height_fine"]["file"]] + ([cuts["file"]] if cuts else [])

    def key(self):
        return "%s|%s|%s" % (sorted(self.box.items()), self.fine.shape, self.fine.dtype)

    def region(self, tile, size):
        west, top = self.box["west"], self.box["north"]
        rows, columns = self.fine.shape
        east0 = (tile.x * size - LAND_MARGIN) / land_samples.CELL
        east1 = ((tile.x + 1) * size + LAND_MARGIN) / land_samples.CELL
        north0 = (tile.y * size - LAND_MARGIN) / land_samples.CELL
        north1 = ((tile.y + 1) * size + LAND_MARGIN) / land_samples.CELL
        i0 = max(0, math.floor((east0 - (west - 0.5)) * land_samples.PER - 0.5))
        i1 = min(columns, math.floor((east1 - (west - 0.5)) * land_samples.PER - 0.5) + 2)
        j0 = max(0, math.floor(((top + 0.5) - north1) * land_samples.PER - 0.5))
        j1 = min(rows, math.floor(((top + 0.5) - north0) * land_samples.PER - 0.5) + 2)
        out = struct.pack("<iiii", i0, i1, j0, j1)
        if i1 <= i0 or j1 <= j0:
            return out
        out += np.ascontiguousarray(self.fine[j0:j1, i0:i1]).tobytes()
        if self.cuts is not None:
            out += np.ascontiguousarray(self.cuts[j0:j1, i0:i1]).tobytes()
        return out

    def at(self, xs, zs):
        return land_samples.sample_drawn_many(self.fine, self.cuts, self.box, np.asarray(xs, np.float64) / land_samples.CELL,
                                              -np.asarray(zs, np.float64) / land_samples.CELL)


def file_sha(path):
    sha = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            sha.update(block)
    return sha.hexdigest()


def inputs_of(world, land):
    names = [kinds.PIECES] + list(land.files)
    return {name: file_sha(os.path.join(world, name)) for name in names if os.path.isfile(os.path.join(world, name))}
