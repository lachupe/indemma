from __future__ import annotations

import hashlib
import struct
import zlib

import numpy as np

from bake.shared import land_samples
from bake.side_chunks import kinds
from bake.side_pieces import tile_pieces

CLOSED = 1
ROLE_MASK = 0x7F
BANK = "mound"
OPENING_ROLES = ("frame", "lintel", "ford", "mouth", "kit_door", "kit_mouth")
COURSE_ROLES = ("core", "hero", "cover", "small", "filler", "enclosure", "join")
BANK_REACH = 5.0
NORMAL = np.dtype([("mesh", "<u4"), ("role", "<u4"), ("closes", "u1"), ("x", "<u2"), ("y", "<u2"), ("z", "<i2"), ("yaw", "<u2"),
                   ("w", "<u2"), ("h", "<u2"), ("rgb", "u1", 3), ("edge", "<u8")])
PLACE = np.dtype([("role", "<u4"), ("x", "<u2"), ("y", "<u2")])


def _crc(names):
    return np.asarray([zlib.crc32(str(name).encode()) for name in names], np.uint32)


class Window:
    def __init__(self, head, fine, cuts):
        self.box = head["box"]
        self.shape = tuple(head["shape"])
        self.origin = (head["window"][0], head["window"][2])
        self.fine, self.cuts = fine, cuts

    def at(self, xs, zs):
        return land_samples.sample_drawn_many(self.fine, self.cuts, self.box, np.asarray(xs, np.float64) / land_samples.CELL,
                                              -np.asarray(zs, np.float64) / land_samples.CELL, self.shape, self.origin)


class Tile:
    __slots__ = ("key", "frame", "storey", "x", "y", "first", "count", "kits", "land", "digest")

    def records(self):
        return range(self.first, self.first + self.count)


class Table:
    def __init__(self, pieces):
        self.size = kinds.TILE
        self.meshes, self.roles, self.edges, flags = [], [], [], []
        mesh_index, role_index, self.edge_index = {}, {}, {}
        frame_index = {"": 0}
        recs, kit_parts, kit_at = [], [], 0
        self.tiles = {}
        first = 0
        for key in sorted(pieces):
            head, rec, kits, fine, cuts = tile_pieces.decode(pieces[key])
            self.size = float(head["tile"])
            meshes = np.asarray([mesh_index.setdefault(name, len(mesh_index)) for name in head["meshes"]], np.int64)
            roles = np.asarray([role_index.setdefault(name, len(role_index)) for name in head["roles"]], np.int64)
            edges = []
            for name, flag in head["edges"]:
                if name not in self.edge_index:
                    self.edge_index[name] = len(self.edge_index)
                    flags.append(flag)
                edges.append(self.edge_index[name])
            out = np.zeros(len(rec), dtype=[("mesh", "<u4"), ("role", "u1")] + [(n, rec.dtype[n]) for n in ("x", "y", "z", "yaw", "w", "h", "rgb", "variant")]
                           + [("edge", "<u4")])
            if len(rec):
                out["mesh"] = meshes[rec["mesh"]]
                out["role"] = roles[rec["role"] & ROLE_MASK] | (rec["role"] & ~np.uint8(ROLE_MASK))
                out["edge"] = np.asarray(edges, np.int64)[rec["edge"]]
                for name in ("x", "y", "z", "yaw", "w", "h", "rgb", "variant"):
                    out[name] = rec[name]
            recs.append(out)
            tile = Tile()
            tile.key = key
            tile.frame = frame_index.setdefault(head["frame"], len(frame_index))
            tile.storey, tile.x, tile.y = int(head["storey"]), int(head["x"]), int(head["y"])
            tile.first, tile.count = first, len(rec)
            tile.kits = (kit_at, kit_at + len(kits))
            tile.land = Window(head["land"], fine, cuts) if head["land"] is not None else None
            tile.digest = hashlib.sha256(pieces[key]).digest()
            kit_parts.append(kits)
            kit_at += len(kits)
            first += len(rec)
            self.tiles[(head["frame"], tile.storey, tile.x, tile.y)] = tile
        self.meshes, self.roles, self.edges = list(mesh_index), list(role_index), list(self.edge_index)
        self.flags = np.asarray(flags, np.uint8)
        self.kit_data = b"".join(kit_parts)
        self.rec = np.concatenate(recs) if recs else np.zeros(0, [("mesh", "<u4"), ("role", "u1"), ("edge", "<u4")])
        self.mesh_of = np.asarray(self.meshes, object)[self.rec["mesh"]] if len(self.rec) else np.asarray([], object)
        self.role_of = self.rec["role"] & ROLE_MASK
        self.opening = np.isin(np.arange(len(self.roles)), [k for k, r in enumerate(self.roles) if r in OPENING_ROLES])
        self.course = np.isin(np.arange(len(self.roles)), [k for k, r in enumerate(self.roles) if r in COURSE_ROLES])
        self.by_key = {tile.key: tile for tile in self.tiles.values()}
        self._names = {number: name for name, number in frame_index.items()}
        self._normal = None

    def neighbour(self, tile, dx, dy):
        return self.tiles.get((self._names[tile.frame], tile.storey, tile.x + dx, tile.y + dy))

    def closed(self, edge):
        return bool(self.flags[edge] & CLOSED)

    def kit_block(self, tile):
        return self.kit_data[tile.kits[0]:tile.kits[1]]

    def bank_records(self, tile):
        return [at for at in tile.records() if self.mesh_of[at] == BANK]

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
            if len(rec):
                out["mesh"] = _crc(self.meshes)[rec["mesh"]]
                out["role"] = _crc(self.roles)[self.role_of]
                out["closes"] = rec["role"] >> 7
                for field in ("x", "y", "z", "yaw", "w", "h", "rgb"):
                    out[field] = rec[field]
                digests = np.asarray([int.from_bytes(hashlib.blake2b(("%s|%d" % (key, int(flag))).encode(), digest_size=8).digest(), "little")
                                      for key, flag in zip(self.edges, self.flags)], np.uint64)
                out["edge"] = digests[rec["edge"]]
            self._normal = out
        return self._normal

    def stamp(self, tile):
        normal = self.normal()
        sha = hashlib.sha256(tile.digest)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                other = self.neighbour(tile, dx, dy)
                if other is None or (dx == 0 and dy == 0):
                    continue
                part = slice(other.first, other.first + other.count)
                openings = np.flatnonzero(self.opening[self.role_of[part]]) + other.first
                places = np.zeros(len(openings), PLACE)
                places["role"] = normal["role"][openings]
                places["x"], places["y"] = self.rec["x"][openings], self.rec["y"][openings]
                banks = self.reaching_banks(tile, other)
                sha.update(struct.pack("<iiII", dx, dy, len(openings), len(banks)))
                sha.update(places.tobytes())
                sha.update(normal[banks].tobytes())
        return sha.hexdigest()
