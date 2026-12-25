from __future__ import annotations

import math
import os
import sys

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import land_tiles as lt  # noqa: E402
import land_tiles_rows as tr  # noqa: E402

from bake.far import land_drawn  # noqa: E402
from bake.shared import cover_codecs as cc  # noqa: E402

REMOVED = ("granite", "layered_rock", "dark_rock", "flagstones", "cobbles", "tiles", "marble", "planks", "elven_paving", "cave_rock", "snow")
KEPT = tuple(k for k, name in enumerate(cc.LAYERS) if name not in REMOVED)
ROCK_SOURCE = cc.L["rock"]
ROCK_PERIOD = 13.0
ROCK_COLOUR_KEPT = 0.18
ROCK_CREVICE = 0.25
ROCK_HEIGHT_FROM = 0.1
ROCK_HEIGHT_SPAN = 0.32
GREY = np.array([0.299, 0.587, 0.114])
WHITE_JOINT = (0.6, 0.48, 0.45)
STREET_STONES = ("street_flags", "setts", "flags")
MOTTLE_PERIOD = 9.0
MOTTLE_SHIFT = (0.29, 0.61)
MOTTLE_SPAN = 0.2
TILES_STRENGTH = 0.55
STONE_KINDS = {"field": (7, 0.27, 32, 0.45), "street_broken": (8, 0.46 * 0.58, 36, 0.45), "street_flags": (8, 0.46 * 0.58, 36, 0.0), "setts": (2, 0.2, 36, 0.0),
               "flags": (1, 0.46, 18, 0.0), "gravel": (5, 0.085, 88, 0.45), "rocks": (6, 0.42, 20, 0.45)}
STONE_OF = {"paved": "field", "cobbles": "field", "broken": "street_broken", "flagstones": "street_flags", "setts": "setts", "dark_setts": "setts", "dwarven_tiles": "flags",
            "gravel": "gravel", "stony": "rocks"}
STONE_WEARS = {"worn": (0.35, 0.12, 0.025), "ruined": (0.55, 0.3, 0.1)}
STREET_WORN = (0.27, 0.10, 0.016)
STONE_LIFT = 2.0
STONE_HEIGHT_MEAN = 0.5
GROUND_ROWS = 28
CROP_ROW_FIRST = GROUND_ROWS
TURN_SAMPLES = 4


def area_matrix(n, size):
    edges = np.arange(size + 1) * n / size
    m = np.zeros((size, n))
    for i in range(size):
        lo, hi = edges[i], edges[i + 1]
        for j in range(int(np.floor(lo)), min(n, int(np.ceil(hi)))):
            m[i, j] = max(0.0, min(hi, j + 1) - max(lo, j))
    return m / m.sum(1, keepdims=True)


def resampled(a, size):
    n = a.shape[0]
    if n == size:
        return a
    m = area_matrix(n, size)
    a = np.tensordot(m, a, (1, 0))
    return np.tensordot(m, a, (1, 1)).transpose(1, 0, 2)


def height_mean(look):
    return float(look[..., 3].mean() / 255)


def to_look(ratio, height):
    return np.dstack([np.clip(ratio * lt.LOOK_SPAN, 0, 255), np.clip(height * 255, 0, 255)]).round().astype(np.uint8)


def to_slope(lean):
    zero = np.zeros(lean.shape[:2] + (2,))
    return np.dstack([np.clip(lean / lt.SLOPE_SPAN * 255 + lt.LOOK_SPAN, 0, 255), zero]).round().astype(np.uint8)


def way_picture(draw, layer, scale, square, size):
    period = scale * 4 if square else lt.PERIOD / lt.SCALE * scale
    fine, broad = ((1, 0, 1), (1, 0, 1)) if square else (lt.FINE_LATTICE, lt.BROAD_LATTICE)
    ratio, lean, height = draw(layer, scale, period / size, period, fine, broad, size, road=True, square=square)
    return ratio / ratio.mean((0, 1)), lean, height, period


def rock_face(cut, size):
    rgb, height = cut[..., :3] / 255.0, cut[..., 3] / 255.0
    grey = rgb @ GREY
    t = np.clip((height - ROCK_HEIGHT_FROM) / ROCK_HEIGHT_SPAN, 0, 1)
    crevice = 1 - ROCK_CREVICE * (1 - t * t * (3 - 2 * t))
    c = (grey[..., None] + (rgb - grey[..., None]) * ROCK_COLOUR_KEPT) * crevice[..., None]
    c = resampled(c, size)
    return c / c.mean((0, 1)), resampled(height[..., None], size)[..., 0]


def mottle_of(noise, period, size):
    turns = max(1, int(round(period / MOTTLE_PERIOD)))
    n = noise.shape[0]
    field = noise[..., 0] / 255.0
    at = lambda seed: ((np.arange(size) + 0.5) / size * turns + seed) * n - 0.5
    x, y = at(MOTTLE_SHIFT[0]), at(MOTTLE_SHIFT[1])
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = (x - x0)[None, :], (y - y0)[:, None]
    read = lambda j, i: field[(y0 + j) % n][:, (x0 + i) % n]
    a = (read(0, 0) * (1 - fx) + read(0, 1) * fx) * (1 - fy) + (read(1, 0) * (1 - fx) + read(1, 1) * fx) * fy
    return (1 - MOTTLE_SPAN / 2 + a * MOTTLE_SPAN)[..., None]


def box_to(a, size):
    k = a.shape[0] // size
    return a.reshape(size, k, size, k, -1).mean((1, 3))


class Stones:
    def __init__(self, draw, noise, size):
        self.chain, self.lean, self.period, self.kind = [], [], [], {}
        for name, (kind, unit, count, grain) in STONE_KINDS.items():
            for condition, wear in STONE_WEARS.items():
                if condition == "worn" and name in STREET_STONES:
                    wear = STREET_WORN
                period = unit * count
                mottle = mottle_of(noise, period, size) if name in STREET_STONES else None
                levels, leans, side = [], [], size
                while side:
                    a, b = draw.stone(kind, period, period / side, wear, grain, side)
                    rgb = a[..., :3] * lt.DRAWN_OVER * lt.LOOK_SPAN
                    if name == "flags":
                        rgb = lt.LOOK_SPAN + (rgb - lt.LOOK_SPAN) * TILES_STRENGTH
                    if mottle is not None:
                        rgb = rgb * box_to(mottle, side)
                    levels.append(np.dstack([np.clip(rgb, 0, 255), np.clip(b[..., 2] * 255, 0, 255)]).round().astype(np.uint8))
                    leans.append(to_slope(b[..., :2]))
                    side //= 2
                self.kind[name, condition] = len(self.chain)
                self.chain.append(levels)
                self.lean.append(leans)
                self.period.append(period)


def ridge_mask(way, share, count, size):
    step_u, step_v = ((0, 1), (-1, 1), (1, 0), (1, 1))[way]
    wide = count / size
    offsets = (np.arange(TURN_SAMPLES) + 0.5) / TURN_SAMPLES if step_u and step_v else np.array([0.5])
    narrow = wide / len(offsets)
    pulse = lambda x: np.floor(x) * share + np.minimum(x - np.floor(x), share)
    at = np.arange(size)
    out = np.zeros((size, size))
    for a in offsets:
        for b in offsets:
            x = (step_u * (at[None, :] + a) + step_v * (at[:, None] + b)) * wide
            out += np.clip((pulse(x + narrow / 2) - pulse(x - narrow / 2)) / narrow, 0, 1)
    return (out / len(offsets) ** 2)[..., None]


def crop_row_picture(look, crop, way, size, period):
    across = math.sqrt(2) if way % 2 else 1.0
    count = int(round(period / (crop["spacing"] * across)))
    ridge = ridge_mask(way, crop["share"], count, size)
    bed, row = crop["bed_colour"], crop["row_colour"]
    whole = bed * (1 - ridge) + row * ridge
    middle = whole.mean((0, 1))
    height = look[crop["bed"]][..., 3:] * (1 - ridge) + look[crop["layer"]][..., 3:] * ridge
    return {"count": count, "repeat": count * crop["spacing"] * across, "middle": middle, "height": height, "ridge": ridge,
            "look": np.dstack([np.clip(whole / middle * lt.LOOK_SPAN, 0, 255), height]).round().astype(np.uint8)}


def crop_pictures(look, colours, flat, size, period):
    table, bases = lt.table_of(flat, "CROP_ROW"), lt.table_of(flat, "BASE")
    out = []
    for k, name in enumerate(cc.CROP_KINDS):
        spacing, share, layer = table[k][0], table[k][1], int(table[k][2])
        bed_at = int(bases[cc.B[name]][0])
        if share <= 0:
            out.append(None)
            continue
        bed = colours.cover_colour(bed_at) * bases[cc.B[name]][2:5] * look[bed_at][..., :3] / lt.LOOK_SPAN
        row = colours.cover_colour(layer) * table[k][3:6] * look[layer][..., :3] / lt.LOOK_SPAN
        out.append({"spacing": spacing, "share": share, "bed": bed_at, "layer": layer, "bed_colour": bed, "row_colour": row})
    return out


class LandSet:
    def __init__(self, draw, noise, flat, palette, size=lt.TEXELS, tone_unit=lt.TONE_UNIT, report=None):
        self.size = size
        self.noise = noise
        self.flat = flat
        self.colours = colours = tr.Colours(flat, palette)
        say = report or (lambda *a: None)
        grounds = lt.GroundTiles(draw, size, tone_unit)
        look, slope = {}, {}
        for k in KEPT:
            look[k], slope[k], _ = grounds.tile(k)
            say("ground", k, cc.LAYERS[k])
        period = lt.PERIOD
        self.layers = []
        self.rows = []
        self.means = []
        at = {}
        for k in KEPT:
            at[k] = len(self.layers)
            self.layers.append((lt.box_mips(look[k]), lt.box_mips(slope[k])))
        for k in range(GROUND_ROWS):
            if k in at:
                self.rows.append((at[k], 1 / period, lt.LIFT, height_mean(look[k])))
            else:
                self.rows.append((0, 0.0, 0.0, 0.0))
            self.means.append((*colours.cover_colour(k), 0.0))
        crops = crop_pictures(look, colours, flat, size, period)

        def crop_row(k, way):
            crop = crops[k]
            made = crop_row_picture(look, crop, way, size, period)
            lean = slope[crop["bed"]].astype(np.float64) * (1 - made["ridge"]) + slope[crop["layer"]].astype(np.float64) * made["ridge"]
            self.rows.append((len(self.layers), 1 / made["repeat"], lt.LIFT, float(made["height"].mean() / 255)))
            self.means.append((*made["middle"], 1.0))
            self.layers.append((lt.box_mips(made["look"]), lt.box_mips(lean.round().astype(np.uint8))))
            say("crop", cc.CROP_KINDS[k], way, made["count"], round(made["repeat"], 3))

        for k, name in enumerate(cc.CROP_KINDS):
            c = crops[k]
            if c is None:
                bed = int(lt.table_of(flat, "BASE")[cc.B[name]][0])
                self.rows.append((at[bed], 1 / period, lt.LIFT, height_mean(look[bed])))
                self.means.append((*colours.cover_colour(bed), 0.0))
                continue
            crop_row(k, 0)
        self.rock = len(self.rows)
        cut = draw.rock(ROCK_SOURCE)
        ratio, height = rock_face(cut, size)
        self.rows.append((len(self.layers), 1 / ROCK_PERIOD, lt.LIFT, float(height.mean())))
        rock_look, rock_slope = to_look(ratio, height), to_slope(np.zeros((size, size, 2)))
        self.layers.append((lt.box_mips(rock_look), lt.box_mips(rock_slope)))
        for ground, long in tr.WAY_PERIODS.items():
            self.rows.append((at[cc.L[ground]], 1 / long, lt.LIFT, height_mean(look[cc.L[ground]])))
        self.way_row = {name: self.rows_of_ground(ground) for name, ground in tr.WAY_TABLE.items()}
        white = cc.ROAD_SURFACES.index("white_stone")
        road = lt.table_of(flat, "ROAD")[white]
        ratio, lean, height, white_period = way_picture(draw, int(road[0]), float(road[7]), bool(road[12] > 0.5), size)
        a = to_look(ratio, height).astype(np.float64)
        joint = 1 + (WHITE_JOINT[0] + WHITE_JOINT[1] * a[..., 3:] / 255 - 1) * WHITE_JOINT[2]
        a[..., :3] *= joint
        a = np.clip(a, 0, 255).round().astype(np.uint8)
        self.way_row["white_stone"] = len(self.rows)
        self.rows.append((len(self.layers), 1 / white_period, lt.LIFT, height_mean(a)))
        self.layers.append((lt.box_mips(a), lt.box_mips(to_slope(lean))))
        self.first_stone = len(self.rows)
        stones = Stones(draw, noise, size)
        self.stone_row = {}
        for key, n in stones.kind.items():
            self.stone_row[key] = len(self.rows)
            self.rows.append((len(self.layers), 1 / stones.period[n], STONE_LIFT, STONE_HEIGHT_MEAN))
            self.layers.append((stones.chain[n], stones.lean[n]))
            say("stone", key)
        self.means += [(0.0, 0.0, 0.0, 0.0)] * (len(self.rows) - len(self.means))
        for way in range(1, land_drawn.ROW_WAYS):
            for name in land_drawn.STRIPED:
                crop = cc.CROP_KINDS.index(name)
                if crops[crop] is None or len(self.rows) != land_drawn.CROP_IDS[crop][way]:
                    raise ValueError("land tiles: the turned row of %s, way %d, is not material %d" % (name, way, land_drawn.CROP_IDS[crop][way]))
                crop_row(crop, way)

    def rows_of_ground(self, ground):
        wanted = list(tr.WAY_PERIODS).index(ground)
        return self.rock + 1 + wanted

    def way_index(self, s, c):
        name = cc.ROAD_SURFACES[s]
        stone = STONE_OF.get(name)
        if stone:
            return self.stone_row[stone, "worn" if cc.ROAD_CONDITIONS[c] in ("kept", "worn") else "ruined"]
        return self.way_row[name]

    def tables(self):
        colours = self.colours
        return {"tiles": tr.listed(tr.padded(self.rows, tr.MAX_TILES, 4)), "means": tr.listed(tr.padded(self.means, tr.MAX_TILES, 4)),
                "spots": tr.listed(tr.spot_rows(colours).reshape(-1, 4)),
                "ways": tr.listed(tr.way_rows(colours, self.way_index).reshape(-1, 4)),
                "bases": tr.listed(tr.base_rows(colours)), "flat": tr.listed(tr.flat_means(self.noise))}
