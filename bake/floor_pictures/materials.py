from __future__ import annotations

import json
import os

import numpy as np

from bake.floor_pictures import kinds
from bake.shared import common

GROUND_MATERIAL = {0: "grass", 1: "forest", 2: "rock", 3: "street_flags"}
EARTH_ROAD = "dirt"
STONE_ROAD = "setts_road"
BED = (0.285, 0.27, 0.21)
MARSH = (0.29, 0.32, 0.235)
BED_KIND = 4
MARSH_KIND = 5


def table():
    with open(os.path.join(common.PROJECT, kinds.MATERIALS), encoding="utf-8") as handle:
        return json.load(handle)["materials"]


def encode(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - 0.055)


def decode(c):
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def mean_colour(materials, name, ground_srgb):
    entry = materials[name]
    share = entry["base"]["ground"] + entry["tint"]["ground"]
    return share * np.asarray(ground_srgb, float) + np.asarray(entry["base"]["colour"]) + np.asarray(entry["tint"]["colour"])


def flat_ground(materials, kind, linear_rgb):
    if kind == BED_KIND or kind == MARSH_KIND:
        return np.asarray(linear_rgb, float)
    return decode(mean_colour(materials, GROUND_MATERIAL[kind], encode(linear_rgb)))


def flat_road(materials, style):
    name = EARTH_ROAD if style is None or style < 2.5 else STONE_ROAD
    return decode(mean_colour(materials, name, (0.0, 0.0, 0.0)))
