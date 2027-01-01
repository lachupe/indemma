import functools
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.far import land_drawn, land_found, land_place  # noqa: E402
from bake.far import land_place_file as lpf  # noqa: E402

UNITS = 3 * lpf.SIDE
POINTS = UNITS // 2
ORIGIN = 8
TILES = [(x, s) for s in (0, 1) for x in (0, 1)]
SPLIT_LIMIT = 400000
PAIR = ("9", "10")
SPOT_KINDS = tuple(range(1, 17))
ROOM_SHIFT = 30


def smooth(rows, columns, phase, scale=1.0):
    y, x = np.meshgrid(np.arange(rows) / scale, np.arange(columns) / scale, indexing="ij")
    return np.stack([128 + 90 * np.sin(x / 61.0 + phase + k) * np.cos(y / 53.0 + 2 * k) for k in range(3)], -1)


def blocks(rng, shape, size):
    small = rng.integers(0, 256, (shape[0] // size + 1, shape[1] // size + 1) + shape[2:], np.uint8)
    return small.repeat(size, 0).repeat(size, 1)[:shape[0], :shape[1]]


class Land:
    def __init__(self, layers=16, seed=3, change=None, spot_change=None):
        rng = np.random.default_rng(seed)
        weight = rng.random((layers, UNITS // 24, UNITS // 24)).repeat(24, 1).repeat(24, 2)
        weight[layers // 2:] *= 0.05
        self.ids = [2 * n for n in range(layers)]
        self.facts = blocks(rng, (UNITS, UNITS, 4), 4)
        self.near = smooth(2 * UNITS, 2 * UNITS, 0.3, 2.0)
        self.far = smooth(UNITS, UNITS, 0.3)
        self.cliff = smooth(UNITS, UNITS, 1.7)
        self.sheer = np.zeros((UNITS, UNITS), np.uint8)
        self.sheer[100:140, 100:140] = 200
        self.told, self.marks_a, self.marks_b = (blocks(rng, (POINTS, POINTS, 4), 2) for _ in range(3))
        self.stony = blocks(rng, (POINTS, POINTS), 2)
        spot = rng.random((len(SPOT_KINDS), POINTS // 11 + 1, POINTS // 11 + 1)).repeat(11, 1).repeat(11, 2)[:, :POINTS, :POINTS]
        spot[len(SPOT_KINDS) // 2:] *= 0.1
        self.spot_weight = spot
        if change is not None:
            change(weight, self)
        if spot_change is not None:
            spot_change(self.spot_weight)
        whole = np.floor(255 * weight / weight.sum(0)).astype(np.uint8)
        whole[0] += (255 - whole.sum(0, dtype=np.int64)).astype(np.uint8)
        self.shares = whole
        spot_total = np.maximum(self.spot_weight.sum(0), 1.0)
        self.spots = np.floor(200 * self.spot_weight / spot_total).astype(np.uint8)

    def cut(self, left, top, wide, high, key=None):
        fine = slice(2 * top + ORIGIN, 2 * (top + high) + ORIGIN), slice(2 * left + ORIGIN, 2 * (left + wide) + ORIGIN)
        half = tuple(slice(2 * part.start, 2 * part.stop) for part in fine)
        coarse = slice(top + ORIGIN // 2, top + high + ORIGIN // 2), slice(left + ORIGIN // 2, left + wide + ORIGIN // 2)
        near = np.clip(self.near[half], 0, 255).astype(np.uint8)
        far = np.clip(self.far[fine], 0, 255).astype(np.uint8)
        bare = owner = far_bare = None
        if key is not None:
            owner = self.owner_of(key)
            texels = owner.repeat(2, 0).repeat(2, 1) > 0
            bare = np.where(texels[..., None], np.clip(near.astype(np.int16) - ROOM_SHIFT, 0, 255), near).astype(np.uint8)
            far_bare = np.where((owner > 0)[..., None], np.clip(far.astype(np.int16) - ROOM_SHIFT, 0, 255), far).astype(np.uint8)
        return land_drawn.LandDrawn(self.ids, self.shares[(slice(None),) + fine], self.facts[fine], near, far, np.clip(self.cliff[fine], 0, 255).astype(np.uint8), bare, far_bare, owner,
                                    {kind: self.spots[n][coarse] for n, kind in enumerate(SPOT_KINDS)}, self.told[coarse], self.marks_a[coarse], self.marks_b[coarse], self.stony[coarse],
                                    self.sheer[fine])

    @staticmethod
    def owner_of(key):
        cx, cy = lpf.field_cells(*key)
        roomy = (cx[None, :] + cy[:, None]) % 2 == 0
        owner = np.where(roomy, 5, 0).astype(np.uint8)
        beside = (cx[None, :] + 1 + cy[:, None]) % 2 == 0
        edge = (np.arange(lpf.SIDE) + lpf.APRON) % 16 >= 13
        return np.where(~roomy & beside & edge[None, :], 6, owner).astype(np.uint8)

    def tile(self, key):
        return self.cut(*land_place.corner_of(key), lpf.POINTS, lpf.POINTS, key)


def painted(seed=5):
    return blocks(np.random.default_rng(seed), (POINTS, POINTS, 8), 2)


def points_at(points, key):
    left, top = land_place.corner_of(key)
    held = points[top + ORIGIN // 2:top + ORIGIN // 2 + lpf.POINTS, left + ORIGIN // 2:left + ORIGIN // 2 + lpf.POINTS]
    return held[..., :4], held[..., 4:]


def blank_mask(seed=11):
    mask = np.zeros((POINTS, POINTS), bool)
    mask[70:90, 60:100] = True
    return mask


def blank_at(key):
    left, top = land_place.corner_of(key)
    return blank_mask()[top + ORIGIN // 2:top + ORIGIN // 2 + lpf.POINTS, left + ORIGIN // 2:left + ORIGIN // 2 + lpf.POINTS]


def weaker_far(rect, x, y):
    west, south, wide, high = rect
    return np.clip(np.maximum(np.maximum(west - x, x - west - wide), np.maximum(south - y, y - south - high)), 0.0, 1.0)


def mini(name, rect_points, land):
    left, top, wide, high = rect_points
    rect = (2 * (left + 4) / 16, -2 * (top + high - 4) / 16, 2 * (wide - 8) / 16, 2 * (high - 8) / 16)
    cut = land.cut(left, top, wide, high)
    return land_place.Mini(name, rect, "FIELD", (left, top), cut)


def other_ground(at, layer, near_colour):
    left, top, wide, high = at

    def change(weight, land):
        weight[:, 2 * top + ORIGIN:2 * (top + high) + ORIGIN, 2 * left + ORIGIN:2 * (left + wide) + ORIGIN] = 0.0
        weight[layer, 2 * top + ORIGIN:2 * (top + high) + ORIGIN, 2 * left + ORIGIN:2 * (left + wide) + ORIGIN] = 1.0
        land.near[4 * top + 2 * ORIGIN:4 * (top + high) + 2 * ORIGIN, 4 * left + 2 * ORIGIN:4 * (left + wide) + 2 * ORIGIN] = near_colour
    return change


def summaries_of(land, minis=(), founds=None):
    return [{key: land_place.summary(key, land.tile(key), minis, what, (founds or {}).get(key)) for key in TILES} for what in (land_place.GROUNDS, land_place.SPOTS)]


def composed(land, minis=(), pairs=(), points=None, homes=None, laid=(), lit=None, codec=1, look=land_place.accent_look):
    points = painted() if points is None else points
    held = tuple(land_place.palettes(part) for part in summaries_of(land, minis))
    tiles = [land_place.built(key, land.tile(key), land_place.neighbours(held, key), *points_at(points, key), (homes or {}).get(key) or no_home(), blank_at(key), pairs, minis,
                              weaker_far, look, codec) for key in TILES]
    exits = {pair: [("9", "north", True)] for pair, *_ in pairs}
    doc = lpf.read_parts(lpf.split(tiles, land_place.words_of(tiles, exits, minis), codec))
    return doc, {key: lpf.compose(doc, key, set(laid), lit) for key in TILES}


@functools.cache
def plain_doc():
    return composed(Land())[0]


def plain_land(lit=None):
    doc = plain_doc()
    return doc, {key: lpf.compose(doc, key, set(), lit) for key in TILES}


def no_home():
    side = (lpf.POINTS, lpf.POINTS)
    return land_place.Way(np.full(side, np.inf), np.zeros((*side, 2)), np.zeros(side), np.zeros(side, bool))


MOUTH = "12:east"
MOUTH_BOX = (80, 90, 12, 10)


def mouth_shape(box=MOUTH_BOX):
    left, top, wide, high = box
    x, y = np.meshgrid(np.arange(left, left + wide), np.arange(top, top + high))
    return x.ravel(), y.ravel()


def hill_land():
    ground = other_ground(MOUTH_BOX, 12, 200.0)
    left, top, wide, high = MOUTH_BOX

    def change(weight, land):
        ground(weight, land)
        for tone in (land.far, land.cliff):
            tone[2 * top + ORIGIN:2 * (top + high) + ORIGIN, 2 * left + ORIGIN:2 * (left + wide) + ORIGIN] = 30.0
    return Land(change=change)


def made_up_file(codec=lpf.TONE_CODEC, limit=lpf.PART_LIMIT):
    box = (30, 40, 30, 20)
    land = Land()
    minis = [mini("space:hall", box, Land(change=other_ground(box, 14, 40.0)))]
    rank = np.ones((12, 18), np.uint8)
    pairs = [(PAIR, (land_place.TILE_POINTS - 9, 50), np.random.default_rng(8).integers(0, 256, (12, 18, 8), np.uint8), rank)]
    hill = hill_land()
    mouths = [(MOUTH, mouth_shape())]
    founds = {key: hill.tile(key) for key in TILES if land_found.meets(key, mouth_shape())}
    held = tuple(land_place.palettes(part) for part in summaries_of(land, minis, founds))
    points = painted()
    tiles = [land_place.built(key, land.tile(key), land_place.neighbours(held, key), *points_at(points, key), no_home(), blank_at(key), pairs, minis, weaker_far,
                              land_place.accent_look, codec, founds.get(key), mouths) for key in TILES]
    exits = {PAIR: [("9", "north", True), ("10", "south", True)]}
    return lpf.split(tiles, land_place.words_of(tiles, exits, minis), codec, limit)


def write_made_up_file(folder, codec=lpf.TONE_CODEC, limit=lpf.PART_LIMIT):
    for name, data in zip(lpf.NAMES, made_up_file(codec, limit), strict=True):
        with open(os.path.join(folder, name), "wb") as handle:
            handle.write(data)


def dumps_of(doc, folder):
    for key, tile in doc.tiles.items():
        subjects = {patch.subject for patch in tile.patches if patch.kind != lpf.ROOMS}
        for label, (laid, lit) in {"base": (set(), None), "all": (subjects, None), "dark": (subjects, set())}.items():
            with open(os.path.join(folder, "%s_%d_%d.bin" % (label, *key)), "wb") as handle:
                handle.write(lpf.compose(doc, key, laid, lit).tobytes())


def write_sample(folder, full=True):
    for name, codec in (("lossy", lpf.TONE_CODEC), ("lossless", 1)):
        if not full and codec != lpf.TONE_CODEC:
            continue
        there = os.path.join(folder, name)
        os.makedirs(there, exist_ok=True)
        write_made_up_file(there, codec)
        if full:
            dumps_of(lpf.read(there), there)
    there = os.path.join(folder, "split")
    os.makedirs(there, exist_ok=True)
    write_made_up_file(there, lpf.TONE_CODEC, SPLIT_LIMIT)
    if full:
        dumps_of(lpf.read(there), there)


if __name__ == "__main__":
    write_sample(sys.argv[1], sys.argv[2:] != ["file"])
