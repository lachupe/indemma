from __future__ import annotations

import math
import zlib
from dataclasses import dataclass

import numpy as np

from bake.coarse_plan import coarse_bodies
from bake.shared import land_codecs, vocab, world_io
from bake.shared.noise import smoothstep, value_noise

SALT = "filler-v1"
DEFAULT_KEEP = (1.0, 0.9, 0.7, 0.4, 0.2)
WANDER = 0.7
MOUNTAIN_LAND = 70.0
HILLY = 2.5
STEEP = 7.0
HILL_SHARE = 0.35
ROAD_CLASS = 0.25
FOREST_EASE = (0.08, 0.35)
RING = 0.5
RING_WANDER = 0.3
WATER = 2
ROAD = 3
WOODED = ("FOREST", "BRUSH")
LAYOUT = ("forest", "space_grounds", "frames", "claimed", "doors", "_world_cells")
PAINT_KIND = "paint.world.tile"
POINTS = 8
DRY = -10000.0


@dataclass(frozen=True)
class Footprint:
    space: str
    rect: tuple
    terrain: str


def string_hash(text):
    held = 5381
    for letter in text:
        held = (held * 33 + ord(letter)) & 0xFFFFFFFF
    return held


SALTED = string_hash(SALT)


def hashed(x, y, k):
    x, y = np.asarray(x, np.int64), np.asarray(y, np.int64)
    h = (x * 73856093 ^ y * 19349663 ^ k * 83492791 ^ SALTED) & 0xFFFFFFFF
    for shift, times in ((16, 2246822519), (13, 3266489917)):
        h ^= h >> shift
        h = (h.astype(np.uint64) * np.uint64(times) & np.uint64(0xFFFFFFFF)).astype(np.int64)
    h ^= h >> 16
    return (h & 16777215) / 16777215.0


def lattice_noise(x, y, octave):
    fx, fy = np.floor(x), np.floor(y)
    tx, ty = (x - fx).astype(np.float32), (y - fy).astype(np.float32)
    tx, ty = tx * tx * (3.0 - 2.0 * tx), ty * ty * (3.0 - 2.0 * ty)
    i, j, k = fx.astype(np.int64), fy.astype(np.int64), 900 + octave
    top = hashed(i, j, k) * (1.0 - tx) + hashed(i + 1, j, k) * tx
    low = hashed(i, j + 1, k) * (1.0 - tx) + hashed(i + 1, j + 1, k) * tx
    return (top * (1.0 - ty) + low * ty) * 2.0 - 1.0


def wander(x, y):
    x, y = np.asarray(x, np.float32), np.asarray(y, np.float32)
    broad, fine = np.float32(0.55), np.float32(1.6)
    return lattice_noise(x * broad, y * broad, 1) * 0.75 + lattice_noise(x * fine, y * fine, 2) * 0.25


def keep_at(x, y, seed, keep, band):
    x, y = np.asarray(x, np.float64), np.asarray(y, np.float64)
    last = min(int(band), len(keep))
    if last <= 0:
        return np.zeros(x.shape)
    ox, oy = np.abs(x - seed[0]), np.abs(y - seed[1])
    d = (np.maximum(ox, oy) + np.hypot(ox, oy)) * 0.5 + wander(x, y) * WANDER
    return np.interp(d, list(range(1, last + 1)) + [last + 0.5], [float(v) for v in keep[:last]] + [0.0])


def factor_of(world, cell):
    here = world["height"](cell)
    if here > MOUNTAIN_LAND:
        return 0.0
    step = max(abs(world["height"]((cell[0] + dx, cell[1] + dy)) - here) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    if step > STEEP:
        return 0.0
    return HILL_SHARE if step > HILLY or cell in world["hills"] else 1.0


def voting(world):
    rooms = {}
    for (x, y), (region, z, *_) in world["seeds"].items():
        seeds = world["filler"][region].get("seeds", coarse_bodies.FOREST_TERRAINS)
        rooms["seed %d %d" % (x, y)] = {"x": x, "y": y, "z": z, "region": region, "terrain": seeds[0]}
    for x, y in world["voters"]:
        rooms["voter %d %d" % (x, y)] = {"x": x, "y": y, "z": 0, "terrain": coarse_bodies.VOTERS[0]}
    return {"rooms": rooms, "filler": world["filler"], "indoor": (), "at_cell": ()}


def band(world):
    found = {}
    for cell, held in coarse_bodies.band_cells(voting(world)).items():
        z = held["z"]
        if world["open"](cell, z) and (z == 0 or world["open"](cell, 0)):
            found[cell] = (held["d"], held["region"], z, tuple(held["seed"]), factor_of(world, cell))
    return found


def forest_world(forest, filler, taken, land, classes, box, height):
    per = classes.shape[1] // (box["east"] - box["west"] + 1)
    kinds = classes.reshape(classes.shape[0] // per, per, classes.shape[1] // per, per, 4).mean(axis=(1, 3)) / 255.0

    def is_open(cell, z):
        j, i = box["north"] - cell[1], cell[0] - box["west"]
        if (cell[0], cell[1], z) in taken or not land(*cell) or not (0 <= j < kinds.shape[0] and 0 <= i < kinds.shape[1]):
            return False
        return kinds[j, i, WATER] <= land_codecs.READ_BAND and kinds[j, i, ROAD] <= ROAD_CLASS

    return {"seeds": forest["seeds"], "voters": [tuple(c) for c in forest["voters"]], "hills": {tuple(c) for c in forest["hills"]},
            "filler": filler, "open": is_open, "height": height}


def points_of(rows, columns, per, box):
    return box["west"] - 0.5 + (columns + 0.5) / per, box["north"] + 0.5 - (rows + 0.5) / per


def forested(classes, band, specs, box):
    out = classes.copy()
    rows, cols = classes.shape[:2]
    per = cols // (box["east"] - box["west"] + 1)
    for cell, (_, region, _, seed, factor) in band.items():
        if factor <= 0.0:
            continue
        spec = specs.get(region) or {}
        j, i = np.mgrid[(box["north"] - cell[1]) * per:(box["north"] - cell[1] + 1) * per, (cell[0] - box["west"]) * per:(cell[0] - box["west"] + 1) * per]
        inside = (i >= 0) & (j >= 0) & (i < cols) & (j < rows)
        j, i = j[inside], i[inside]
        was = classes[j, i]
        x, y = points_of(j, i, per, box)
        share = byte(smoothstep(*FOREST_EASE, keep_at(x, y, seed, spec.get("keep", DEFAULT_KEEP), spec.get("band", coarse_bodies.REACH_MOST))))
        dry = (was[:, WATER] <= land_codecs.READ_BAND * 255.0) & (was[:, ROAD] <= ROAD_CLASS * 255.0)
        out[j, i, 0] = np.where(dry, np.maximum(share, was[:, 0]), was[:, 0])
    return out


def byte(share):
    return np.clip(np.floor(share * 255.0 + 0.5), 0, 255).astype(np.uint8)


def footprints(layout):
    found = []
    spaces = layout["frames"]["spaces"]
    for space, record in sorted(layout["space_grounds"].items()):
        if "mg" in record:
            fit = spaces[space].get("front_fit") or {}
            (x, y), (w, h) = fit.get("at", (0.0, 0.0)), fit.get("size", (0.0, 0.0))
            found.append(Footprint(str(space), (x - w * 0.5, y - h * 0.5, w, h), str(record["mg"])))
    return found


def ground_class(terrain):
    if terrain in WOODED:
        return np.array([255.0, 0.0, 0.0])
    return np.array([0.0, 0.0, float(land_codecs.WATER_RIVER) if terrain in vocab.terrain("water_and_under") else 0.0])


def miniature_share(rect, x, y):
    x, y = np.asarray(x, np.float64), np.asarray(y, np.float64)
    west, south, wide, high = rect
    away = np.hypot(np.maximum(np.maximum(west - x, x - west - wide), 0.0), np.maximum(np.maximum(south - y, y - south - high), 0.0))
    loose = 0.7 * value_noise(x * 1.6, y * 1.6) + 0.3 * value_noise(x * 4.1 + 17.3, y * 4.1 + 5.9)
    return np.where(away <= 0.0, 0.0, smoothstep(0.0, 1.0, (away - RING_WANDER * loose) / RING))


def own_box(classes, footprint, box):
    rows, cols = classes.shape[:2]
    per = cols // (box["east"] - box["west"] + 1)
    west, south, wide, high = footprint.rect
    reach = RING + RING_WANDER
    i0, i1 = math.floor((west - reach - box["west"] + 0.5) * per), math.ceil((west + wide + reach - box["west"] + 0.5) * per)
    j0, j1 = math.floor((box["north"] + 0.5 - south - high - reach) * per), math.ceil((box["north"] + 0.5 - south + reach) * per)
    return slice(max(j0, 0), min(j1, rows)), slice(max(i0, 0), min(i1, cols))


def with_miniature(classes, footprint, box):
    out = classes.copy()
    per = classes.shape[1] // (box["east"] - box["west"] + 1)
    j, i = np.mgrid[own_box(classes, footprint, box)]
    x, y = points_of(j, i, per, box)
    share = miniature_share(footprint.rect, x, y)[..., None]
    was = classes[j, i, :3]
    laid = np.clip(np.floor(ground_class(footprint.terrain) * (1.0 - share) + was * share + 0.5), 0, 255)
    out[j, i, :3] = np.where(share < 1.0, laid, was)
    return out


def changed(before, after):
    rows, cols = np.nonzero((before != after).any(-1))
    return (int(cols.min()), int(rows.min()), int(cols.max()) + 1, int(rows.max()) + 1) if len(rows) else None


def taken_cells(layout):
    return set(layout["_world_cells"]) | set(layout["claimed"]["cells"].get("", ())) | set(layout["doors"]["side_cells"].get("", ()))


def paint_piece(name, data):
    y0, y1, x0, x1 = (int(v) for v in name.split("_"))
    raw = zlib.decompress(data)
    size = (y1 - y0) * (x1 - x0) * 4
    return (y0, y1, x0, x1), [np.frombuffer(raw, np.uint8, size, at).reshape(y1 - y0, x1 - x0, 4) for at in (0, size)]


def painted(tiles, shape):
    held = np.zeros(shape + (2,), np.uint8)
    for name, data in tiles.items():
        (y0, y1, x0, x1), (points, _ways) = paint_piece(name, data)
        held[y0:y1, x0:x1] = points[..., (0, 3)]
    return held


def water_levels(runs, reaches, sheet, shape):
    label = world_io.runs_labels(runs, shape, np.uint16)
    level = np.full(max((int(r["id"]) for r in reaches), default=0) + 1, 0.0, np.float32)
    for reach in reaches:
        level[int(reach["id"])] = reach["level"]
    out = np.where(label > 0, level[label], np.float32(DRY))
    if sheet is not None:
        heads, heights = np.asarray(sheet[0], np.int64), np.asarray(sheet[1], np.float32)
        length = heads[:, 2]
        along = np.arange(int(length.sum())) - np.repeat(np.cumsum(length) - length, length)
        rows, columns = np.repeat(heads[:, 0], length), np.repeat(heads[:, 1], length) + along
        laid = (label[rows, columns] > 0) & ~np.isnan(heights)
        out[rows[laid], columns[laid]] = heights[laid]
    return out


class Points:
    def __init__(self, box, heights, cuts, paint, levels):
        self.box, self.heights, self.cuts, self.paint, self.levels = box, heights, cuts, paint, levels

    def window(self, left, top, cells):
        rows, columns = self.heights.shape
        i = np.arange(cells * POINTS) + (left - self.box["west"]) * POINTS
        j = np.arange(cells * POINTS) + (top + self.box["north"]) * POINTS
        at = np.ix_(np.clip(j, 0, rows - 1), np.clip(i, 0, columns - 1))
        inside = ((j >= 0) & (j < rows))[:, None] & ((i >= 0) & (i < columns))[None, :]
        paint = np.where(inside[..., None], self.paint[at], 0).astype(np.uint8)
        laid = np.zeros((len(j), 2 * len(i), 4), np.uint8)
        laid[:, :len(i), 0], laid[:, :len(i), 1], laid[:, :len(i), 3] = paint[..., 0], 255, paint[..., 1]
        laid[:, len(i):, :2] = 255
        cuts = np.zeros(inside.shape, np.uint8) if self.cuts is None else np.where(inside, self.cuts[at], 0).astype(np.uint8)
        return (self.heights[at].astype("<f2"), cuts, laid, np.where(inside, self.levels[at], DRY).astype("<f4"))
