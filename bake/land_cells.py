"""What a cell of the world is, as the land decided it: sea (the classes' water over the sea's cut) and land (the drawn land above 0.5
at the cell's middle). The one owner of these two cell facts (FEAT.586): every reader that asks them of a whole cell asks here.

    LandCells(folder).sea(xs, ys), .land(xs, ys)

`sea` is the mean of the cell's classes.bin texels, summed in float32 in the texels' order, its blue at or over
land_codecs.READ_SEA; `land` is shape_checks.sample_drawn_many() at the cell's middle (the land as drawn, on the fine grid and its
cuts) over 0.5. A cell outside the world's box is neither."""
from __future__ import annotations

import numpy as np

from bake import land_codecs, shape_checks
from bake.world_io import as_folder, read_raster

LAND_OVER = 0.5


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
            cuts = shape_checks.load_cuts(self.world)
            self._cuts = cuts if cuts is not None and cuts.shape == self.fine.shape else None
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
        drawn = shape_checks.sample_drawn_many(self.fine, self.cuts, self.box, xs.astype(np.float64), ys.astype(np.float64))
        return self.inside(xs, ys) & (drawn > LAND_OVER)
