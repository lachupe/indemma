from __future__ import annotations

import os
import re
import sys

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from land_tiles import table_of  # noqa: E402

from bake.shared import cover_codecs as cc  # noqa: E402

LUMA = np.array([0.2126, 0.7152, 0.0722])
ROAD_STONES = "src/shared/world/shaders/road_stones.gdshaderinc"
GROUND_PICTURES = "src/shared/world/shaders/ground_pictures.gdshaderinc"
DWARVEN_TILES_SRGB = (0.60, 0.59, 0.57)
STONE_SIZE = {"paved": 0.27, "cobbles": 0.27, "flagstones": 0.267, "broken": 0.267, "dwarven_tiles": 0.46, "setts": 0.2, "gravel": 0.085, "stony": 0.42}
WET = {"mud": (0.45, 0.6, 0.55), "rutted": (0.0, 0.35, 0.3), "broken": (0.08, 0.0, 0.15)}
KERB = (1.0, 0.92, 0.6, 0.5)
FLOWERS = (1, 3)
SPOT_STRENGTH_GAIN = 1.5
SPOT_STRENGTH_MOST = 0.6
TREE_SHADE = (0.25, 0.7)
HOLLOW_BAND = (0.38, 0.4)
MAX_TILES = 64
MAX_SPOTS = 25
WAY_TABLE = {"unknown": "packed_earth", "dirt": "packed_earth", "grassy": "packed_earth", "rutted": "packed_earth", "mud": "mud", "sand": "sand"}
WAY_PERIODS = {"packed_earth": 14.3, "mud": 14.3, "sand": 16.5}


def encoded(c):
    c = np.asarray(c, np.float64)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - 0.055)


def shader_text(rel):
    with open(os.path.join(ROOT, rel)) as handle:
        return handle.read()


def shader_constant(rel, name):
    found = re.search(r"const (?:float|vec3) %s = (?:vec3\()?([^;)]*)\)?;" % name, shader_text(rel))
    values = [float(x) for x in found[1].split(",")]
    return values if len(values) > 1 else values[0]


def street_tone_power():
    return shader_constant(ROAD_STONES, "STREET_TONE_POWER")


def mean_drawn_encodes():
    body = re.search(r"vec3 cover_mean_drawn\(int layer\) \{\s*return ([^;]*);", shader_text(GROUND_PICTURES))
    return body[1].startswith("srgb_in(")


class Colours:
    def __init__(self, flat, palette):
        self.flat = flat
        self.layers = table_of(flat, "LAYER")
        self.grass = encoded(np.array([float(x) for x in palette["grass_color"]]))
        self.meadow = encoded(np.array([float(x) for x in palette["meadow_color"]]))

    def cover_mean_drawn(self, layer):
        return encoded(self.layers[layer][:3])

    def layer_base(self, layer):
        mean = self.cover_mean_drawn(layer)
        grey = mean @ LUMA
        return grey + (mean - grey) * self.layers[layer][3]

    def cover_colour(self, layer):
        if layer == 0:
            return self.grass * [1.04, 1.0, 0.88]
        if layer == 1:
            return self.grass
        if layer == 2:
            return self.meadow * [0.9, 0.97, 0.9]
        c = self.layer_base(layer)
        ref = self.grass @ LUMA
        return c * np.clip(c @ LUMA, self.layers[layer][4] * ref, self.layers[layer][5] * ref) / (c @ LUMA)

    def base_row(self, layer, tint=(1, 1, 1)):
        c = self.layer_base(layer)
        return np.array([*(c * np.array(tint)), c @ LUMA])


def over(row):
    return np.array([*(np.asarray(row[:3]) / row[3]), row[3]])


def street_stone(power):
    return {"flagstones": np.array(shader_constant(ROAD_STONES, "STREET_FLAGS_SRGB")) ** power,
            "setts": np.array(shader_constant(ROAD_STONES, "STREET_SETTS_SRGB")) ** power,
            "dwarven_tiles": np.array(DWARVEN_TILES_SRGB) ** power}


def way_rows(colours, rows_of, power=None):
    flat = colours.flat
    road, wear = table_of(flat, "ROAD"), table_of(flat, "ROAD_CONDITION")
    fixed = street_stone(street_tone_power() if power is None else power)
    out = np.zeros((len(cc.ROAD_SURFACES), len(cc.ROAD_CONDITIONS), 6, 4))
    for s, name in enumerate(cc.ROAD_SURFACES):
        r = road[s]
        base = colours.base_row(int(r[0]), r[1:4])
        if name in fixed:
            base = np.array([*fixed[name], fixed[name] @ LUMA])
        paved = r[12] > 0.5
        stones = paved or name in ("gravel", "stony")
        lo, hi = (0.0, 1e4) if name in fixed else (0.74, 0.88) if stones else (0.9, 1.12)
        for c, condition in enumerate(cc.ROAD_CONDITIONS):
            q = wear[c]
            kerb = 0.0
            if paved and not (name == "broken" and c > 1):
                kerb = 0.5 if name == "broken" else KERB[c]
            wet = np.array(WET.get(name, (0.0, 0.0, 0.0)))
            if condition == "ruined" and name != "sand":
                wet = wet + (0.12, 0.15, 0.15)
            elif condition == "kept":
                wet = wet * 0.5
            wet[0] = min(wet[0], 0.5)
            out[s, c] = [(rows_of(s, c), r[4], r[5] * q[1], r[9]), (*(base[:3] / base[3]), base[3]),
                         (lo, hi, r[11] + q[3] * (1.0 if paved else 0.4), 0.0 if name == "broken" else r[6]),
                         (r[10], q[2], 0.0 if r[10] > 0 else q[0] * (0.3 if paved else 1.0), kerb), (*wet, 0.0),
                         (float(paved), STONE_SIZE.get(name, 0.0), float(name == "white_stone"), float(name == "grassy"))]
    return out


def spot_rows(colours):
    accents = table_of(colours.flat, "ACCENT")
    out = np.zeros((MAX_SPOTS, 3, 4))
    for k in range(1, MAX_SPOTS):
        layer, tint, strength, scale = int(accents[k][0]), accents[k][1:4], accents[k][4], accents[k][5]
        stone = (0, 0, 0, 0)
        if k in FLOWERS:
            stone = (0, 0, 0, -1)
        elif layer >= 0:
            c = colours.cover_colour(layer)
            stone = (*c, c @ LUMA)
        out[k] = [(scale * 2.2, scale * 0.8, k * 0.137, k * 0.291), (*tint, min(strength * SPOT_STRENGTH_GAIN, SPOT_STRENGTH_MOST)), stone]
    return out


def base_rows(colours):
    base = colours.base_row
    return np.array([over(base(cc.L["packed_earth"])), (*colours.cover_colour(cc.L["leaf_drift"]), 1), (*colours.cover_colour(cc.L["mud"]), 1),
                     over(base(cc.L["sand"])), over(base(cc.L["granite"])), over(base(cc.L["elven_paving"]))])


def flat_means(noise):
    smooth = lambda t: t * t * (3 - 2 * t)
    low, high = TREE_SHADE[0], TREE_SHADE[1] - TREE_SHADE[0]
    crowns = float(smooth(np.clip((noise[..., 1] / 255.0 - low) / high, 0, 1)).mean())
    mixed = noise[..., 1] / 255.0 * 0.65 + (noise[..., 2] / 255.0).mean() * 0.35
    hollows = np.clip((mixed - HOLLOW_BAND[0]) / HOLLOW_BAND[1], 0, 1)
    return [crowns, float(smooth(hollows).mean())]


def padded(rows, count, width):
    out = np.zeros((count, width))
    out[:len(rows)] = rows
    return out


def listed(a, places=6):
    return np.round(np.asarray(a, np.float64), places).tolist()
