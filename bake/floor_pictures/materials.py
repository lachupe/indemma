from __future__ import annotations

import json
import os

import numpy as np

from bake.floor_pictures import kinds
from bake.shared import common

BED_KIND = 4
MARSH_KIND = 5
NEUTRAL_FLAT = 0.3


class MissingMaterial(RuntimeError):
    pass


class Table:
    def __init__(self, document):
        self.kinds = {int(k): v for k, v in document["kinds"].items()}
        self.road_styles = {int(k): v for k, v in document["road_styles"].items()}
        self.mean = {name: row["mean"] for name, row in document["materials"].items() if "mean" in row}
        self.used = {}

    def name_of(self, kind):
        if kind not in self.kinds:
            raise MissingMaterial("floor pictures (8u): the ground kind %d is not in the table 'kinds' of %s; add it with tools/floor_tiles.py" % (kind, kinds.MATERIALS))
        return self.named(self.kinds[kind])

    def style_name(self, style):
        if style not in self.road_styles:
            raise MissingMaterial("floor pictures (8u): the road style %d is not in the table 'road_styles' of %s; add it with tools/floor_tiles.py" % (style, kinds.MATERIALS))
        return self.named(self.road_styles[style])

    def named(self, name):
        if name not in self.mean:
            raise MissingMaterial("floor pictures (8u): the material %s has no row 'mean' in %s; run tools/floor_tiles.py" % (name, kinds.MATERIALS))
        self.used[name] = self.mean[name]
        return name

    def flat_ground(self, kind, ground_srgb):
        row = self.mean[self.name_of(kind)]
        return np.asarray(row["colour"], float) + np.asarray(row["ground"], float) * np.asarray(ground_srgb, float)

    def fixed(self, kind):
        return not np.any(np.asarray(self.mean[self.name_of(kind)]["ground"], float))

    def flat_road(self, style):
        if style is None:
            return np.full(3, NEUTRAL_FLAT)
        return np.asarray(self.mean[self.style_name(int(style))]["colour"], float)

    def key(self, kind_ids, styles):
        names = sorted({self.name_of(k) for k in kind_ids} | {self.style_name(int(s)) for s in styles})
        return {name: self.mean[name] for name in names}


def table():
    with open(os.path.join(common.PROJECT, kinds.MATERIALS), encoding="utf-8") as handle:
        return Table(json.load(handle))


def encode(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - 0.055)
