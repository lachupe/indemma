"""What a cell of the world is, as the land decided it: sea (the classes' water over the sea's cut) and land (the drawn land above 0.5
at the cell's middle). The one owner of these two cell facts (FEAT.586): every reader that asks them of a whole cell reads them here,
or in the file written from them (land_cells.bin: one byte a cell, bit 0 sea, bit 1 land, rows north to south over world.json's
`box`, deflated; world.json `land_cells` {file, width, height, sha256}). The game reads only the file.

    LandCells(folder).sea(xs, ys), .land(xs, ys), .tiles()          write(folder, box, tiles)

`sea` is the mean of the cell's classes.bin texels, summed in float32 in the texels' order, its blue at or over
land_codecs.READ_SEA; `land` is land_samples.sample_drawn_many() at the cell's middle (the land as drawn, on the fine grid and its
cuts) over 0.5. A cell outside the world's box is neither."""
from __future__ import annotations

import hashlib
import zlib

import numpy as np

from bake.shared import land_samples
from bake.shared import land_codecs
from bake.shared.world_io import as_folder, read_raster

LAND_OVER = 0.5
SEA, LAND = 1, 2
TILE = 32
FILE = "land_cells.bin"


class NoLand(ValueError):
    pass


class LandCells:
    def __init__(self, folder):
        self.world = as_folder(folder)
        meta = self.world.meta
        if "height_fine" not in meta:
            raise NoLand("%s: world.json names no height_fine" % getattr(self.world, "root", folder))
        box = meta["box"]
        self.box = box
        self.west, self.east, self.south, self.north = int(box["west"]), int(box["east"]), int(box["south"]), int(box["north"])
        self.width, self.height = self.east - self.west + 1, self.north - self.south + 1
        self._classes = None
        self._fine = None
        self._cuts = False

    @property
    def classes(self):
        if self._classes is None:
            spec = self.world.meta.get("classes")
            self._classes = read_raster(self.world, spec, depth=4) if spec else np.zeros((0, 0, 4), np.uint8)
        return self._classes

    @property
    def fine(self):
        if self._fine is None:
            self._fine = self.world.fine
        return self._fine

    @property
    def cuts(self):
        if self._cuts is False:
            cuts = land_samples.load_cuts(self.world)
            if cuts is not None and cuts.shape != self.fine.shape:
                raise NoLand("%s: the cuts raster %s does not fit the fine grid %s" % (getattr(self.world, "root", ""), cuts.shape, self.fine.shape))
            self._cuts = cuts
        return self._cuts

    def inside(self, xs, ys):
        return (xs >= self.west) & (xs <= self.east) & (ys >= self.south) & (ys <= self.north)

    def sea(self, xs, ys):
        xs, ys = np.asarray(xs, np.int64), np.asarray(ys, np.int64)
        classes = self.classes
        rows, columns = classes.shape[:2]
        if not rows or not columns:
            return np.zeros(xs.shape, bool)
        across, down = max(columns // self.width, 1), max(rows // self.height, 1)
        total = np.zeros(xs.shape, np.float32)
        for j in range(down):
            py = np.clip((self.north - ys) * down + j, 0, rows - 1)
            for i in range(across):
                px = np.clip((xs - self.west) * across + i, 0, columns - 1)
                total = (total + (classes[py, px, 2].astype(np.float64) / 255.0).astype(np.float32)).astype(np.float32)
        mean = (total / np.float32(across * down)).astype(np.float32)
        return self.inside(xs, ys) & (mean.astype(np.float64) >= land_codecs.READ_SEA)

    def land(self, xs, ys):
        xs, ys = np.asarray(xs, np.int64), np.asarray(ys, np.int64)
        if not xs.size:
            return np.zeros(xs.shape, bool)
        drawn = land_samples.sample_drawn_many(self.fine, self.cuts, self.box, xs.astype(np.float64), ys.astype(np.float64))
        return self.inside(xs, ys) & (drawn > LAND_OVER)

    def raster(self):
        ys, xs = np.meshgrid(np.arange(self.north, self.south - 1, -1, dtype=np.int64), np.arange(self.west, self.east + 1, dtype=np.int64),
                             indexing="ij")
        xs, ys = xs.ravel(), ys.ravel()
        bits = np.where(self.sea(xs, ys), SEA, 0) | np.where(self.land(xs, ys), LAND, 0)
        return bits.astype(np.uint8).reshape(self.height, self.width)

    def tiles(self):
        """{"tx,ty": bytes}: the cells of each TILE x TILE world tile (cells tx*TILE.. east, ty*TILE.. north) the box meets, one byte a
        cell, rows north to south; a cell outside the box is 0."""
        bits = self.raster()
        out = {}
        for ty in range(self.south // TILE, self.north // TILE + 1):
            for tx in range(self.west // TILE, self.east // TILE + 1):
                tile = np.zeros((TILE, TILE), np.uint8)
                x0, y1 = tx * TILE, ty * TILE + TILE - 1
                for j in range(TILE):
                    y = y1 - j
                    if y < self.south or y > self.north:
                        continue
                    a, b = max(x0, self.west), min(x0 + TILE - 1, self.east)
                    tile[j, a - x0:b - x0 + 1] = bits[self.north - y, a - self.west:b - self.west + 1]
                out["%d,%d" % (tx, ty)] = tile.tobytes()
        return out


class CellBits:
    def __init__(self, west, north, bits):
        self.west, self.north = int(west), int(north)
        self.height, self.width = bits.shape
        self.bits = bits

    def _at(self, xs, ys):
        i, j = np.asarray(xs, np.int64) - self.west, self.north - np.asarray(ys, np.int64)
        inside = (i >= 0) & (j >= 0) & (i < self.width) & (j < self.height)
        out = np.zeros(i.shape, np.uint8)
        out[inside] = self.bits[j[inside], i[inside]]
        return out

    def sea(self, xs, ys):
        return (self._at(xs, ys) & SEA) != 0

    def land(self, xs, ys):
        return (self._at(xs, ys) & LAND) != 0


class CellFile(CellBits):
    """The cell facts as land_cells.bin holds them (what the game reads)."""

    def __init__(self, folder):
        world = as_folder(folder)
        spec = world.meta.get("land_cells")
        if not spec:
            raise NoLand("%s: world.json names no land_cells (bake/edge_land/land_cells_step.py writes it)" % getattr(world, "folder", folder))
        box = world.meta["box"]
        super().__init__(box["west"], box["north"], read_raster(world, spec))


class CellTiles(CellBits):
    """The cell facts as the `land_cells` pieces of one stage hold them (what the steps after the land read): `tiles` {"tx,ty": bytes}."""

    def __init__(self, box, tiles):
        super().__init__(box["west"], box["north"], assemble(box, tiles))


class TilesShort(ValueError):
    pass


def assemble(box, tiles):
    """The box's cells (rows north to south) from tiles() as their pieces hold them; a tile the box meets that is not held raises."""
    west, east, south, north = int(box["west"]), int(box["east"]), int(box["south"]), int(box["north"])
    bits = np.zeros((north - south + 1, east - west + 1), np.uint8)
    for ty in range(south // TILE, north // TILE + 1):
        for tx in range(west // TILE, east // TILE + 1):
            data = tiles.get("%d,%d" % (tx, ty))
            if data is None or len(data) != TILE * TILE:
                raise TilesShort("land_cells: tile %d,%d of the box is not held" % (tx, ty))
            tile = np.frombuffer(data, np.uint8).reshape(TILE, TILE)
            x0, y1 = tx * TILE, ty * TILE + TILE - 1
            for j in range(TILE):
                y = y1 - j
                if y < south or y > north:
                    continue
                a, b = max(x0, west), min(x0 + TILE - 1, east)
                bits[north - y, a - west:b - west + 1] = tile[j, a - x0:b - x0 + 1]
    return bits


def write(folder, box, tiles):
    """land_cells.bin in `folder` from `tiles`; returns world.json's `land_cells` spec (the caller writes world.json)."""
    world = as_folder(folder)
    bits = assemble(box, tiles)
    data = zlib.compress(bits.tobytes(), 9)
    world.write_bytes(FILE, data)
    return {"file": FILE, "width": int(bits.shape[1]), "height": int(bits.shape[0]), "sha256": hashlib.sha256(data).hexdigest(),
            "bytes": len(data)}
