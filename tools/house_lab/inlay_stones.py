"""Paints a floor picture stone by stone: a drawing of numbered regions becomes set stones with joints, wear and relief, as one flat sheet whose lost and outer stones are cut out so the floor below shows."""
from __future__ import annotations

import math
from dataclasses import dataclass, field
from itertools import pairwise

import numpy as np
from PIL import Image, ImageDraw

from tools.house_lab.log_parts import packed

LIFT = 0.024
AWAY = 1e9


@dataclass
class Drawing:
    pixels: int
    wide: float
    deep: float
    colours: list = field(default_factory=lambda: [None])

    def __post_init__(self):
        self.scale = self.pixels / self.wide
        self.size = (self.pixels, round(self.deep * self.scale))
        self.image = Image.new("I", self.size, 0)
        self.pen = ImageDraw.Draw(self.image)

    def stone(self, *tones: str) -> int:
        self.colours.append([tuple(int(tone[i:i + 2], 16) for i in (0, 2, 4)) for tone in tones])
        return len(self.colours) - 1

    def spot(self, x: float, y: float) -> tuple[float, float]:
        return self.size[0] / 2 + x * self.scale, self.size[1] / 2 - y * self.scale

    def shape(self, points, stone: int) -> None:
        self.pen.polygon([self.spot(*p) for p in points], fill=stone)

    def disc(self, x: float, y: float, across: float, up: float, stone: int, turn: float = 0.0) -> None:
        self.shape(ring(x, y, across, up, turn), stone)

    def stroke(self, points, wide: float, narrow: float, stone: int) -> None:
        line = curve(points)
        for i, (x, y) in enumerate(line):
            reach = (wide + (narrow - wide) * i / (len(line) - 1)) / 2
            self.disc(x, y, reach, reach, stone)

    def regions(self) -> np.ndarray:
        return np.asarray(self.image, dtype=np.int32)


def ring(x, y, across, up, turn=0.0, steps=72):
    c, s = math.cos(turn), math.sin(turn)
    spots = [(across * math.cos(math.tau * k / steps), up * math.sin(math.tau * k / steps)) for k in range(steps)]
    return [(x + c * a - s * b, y + s * a + c * b) for a, b in spots]


def curve(points, steps=26):
    line = [points[0], *points, points[-1]]
    made = []
    for a, b, c, d in zip(line, line[1:], line[2:], line[3:], strict=False):
        for k in range(steps):
            t = k / steps
            made.append(tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d, strict=True)))
    return [*made, points[-1]]


def soft(values: np.ndarray, reach: int) -> np.ndarray:
    for _ in range(3):
        for axis in (0, 1):
            pad = [(reach + 1, reach) if k == axis else (0, 0) for k in range(2)]
            total = np.cumsum(np.pad(values, pad, mode="edge"), axis=axis, dtype=np.float64)
            size = values.shape[axis]
            values = (np.take(total, np.arange(size) + 2 * reach + 1, axis) - np.take(total, np.arange(size), axis)) / (2 * reach + 1)
    return values


def edge_distance(regions: np.ndarray) -> np.ndarray:
    """How many pixels each one lies from the nearest edge between two regions."""
    high, wide = regions.shape
    edge = np.zeros(regions.shape, bool)
    edge[:, 1:] |= regions[:, 1:] != regions[:, :-1]
    edge[1:] |= regions[1:] != regions[:-1]
    y, x = np.indices(regions.shape)
    near_y, near_x = np.where(edge, y, -99999), np.where(edge, x, -99999)
    step = max(high, wide) // 2
    while step:
        for dy in (-step, 0, step):
            for dx in (-step, 0, step):
                at_y, at_x = np.clip(y + dy, 0, high - 1), np.clip(x + dx, 0, wide - 1)
                other_y, other_x = near_y[at_y, at_x], near_x[at_y, at_x]
                nearer = (other_y - y) ** 2 + (other_x - x) ** 2 < (near_y - y) ** 2 + (near_x - x) ** 2
                near_y, near_x = np.where(nearer, other_y, near_y), np.where(nearer, other_x, near_x)
        step //= 2
    return np.hypot(near_y - y, near_x - x)


def along_edges(distance: np.ndarray, reach: int) -> np.ndarray:
    down, across = np.gradient(soft(distance, 2))
    turn = 4 * np.arctan2(down, across)
    return np.arctan2(soft(np.sin(turn), reach), soft(np.cos(turn), reach)) / 4


def settle(turns: np.ndarray, distance: np.ndarray, size: float, rounds: int, rng):
    """Square stones of `size` pixels that lie along the picture's edges (Hausner's oriented centroids)."""
    high, wide = turns.shape
    y, x = np.meshgrid(np.arange(size / 2, high, size), np.arange(size / 2, wide, size), indexing="ij")
    spots = np.stack((x.ravel(), y.ravel()), 1) + rng.uniform(-0.15, 0.15, (x.size, 2)) * size
    reach = math.ceil(size * 1.25)
    weight = (distance > 1.5).ravel().astype(float) + 0.02
    grid_y, grid_x = np.indices(turns.shape)
    for _ in range(rounds):
        best, owner = np.full(turns.shape, AWAY, np.float32), np.zeros(turns.shape, np.int32)
        spots = np.clip(spots, 0, (wide - 1, high - 1))
        ways = turns[spots[:, 1].astype(int), spots[:, 0].astype(int)]
        for i, ((cx, cy), way) in enumerate(zip(spots, ways, strict=False)):
            left, top = max(0, int(cx) - reach), max(0, int(cy) - reach)
            part = np.s_[top:int(cy) + reach + 1, left:int(cx) + reach + 1]
            dx, dy = grid_x[part] - cx, grid_y[part] - cy
            c, s = math.cos(way), math.sin(way)
            far = np.maximum(abs(dx * c + dy * s), abs(dy * c - dx * s))
            nearer = far < best[part]
            best[part][nearer] = far[nearer]
            owner[part][nearer] = i
        flat = owner.ravel()
        total = np.maximum(np.bincount(flat, weight, len(spots)), 1e-6)
        spots = np.stack([np.bincount(flat, weight * grid.ravel(), len(spots)) / total for grid in (grid_x, grid_y)], 1)
    return spots, owner, best


@dataclass
class Wear:
    lost: float = 0.01
    edge: float = 0.0
    fade: float = 0.0
    dirt: float = 0.2
    cracks: tuple = ()
    cut: bool = False
    mortar: tuple = (112, 104, 92)
    stone_size: float = 0.07
    joint: float = 0.1
    seed: int = 1


def cloud(shape, reach, rng):
    raw = soft(rng.normal(size=shape), reach)
    return (raw - raw.mean()) / raw.std()


def lay(drawing: Drawing, wear: Wear):
    rng = np.random.default_rng(wear.seed)
    regions = drawing.regions()
    distance = edge_distance(regions)
    size = wear.stone_size * drawing.scale
    spots, owner, far = settle(along_edges(distance, max(2, round(size / 2))), distance, size, 9, rng)
    at = np.clip(spots.astype(int), 0, (regions.shape[1] - 1, regions.shape[0] - 1))
    middle = regions[at[:, 1], at[:, 0]]
    count = len(spots)
    region = regions if wear.cut else middle[owner]
    most = max(len(tones) for tones in drawing.colours[1:])
    table = np.array([[(tones or [(0, 0, 0)])[k % len(tones or [0])] for k in range(most)] for tones in drawing.colours], float)
    colour = table[region, rng.integers(0, 60, count)[owner] % most]
    if not wear.cut:
        lengths = np.array([len(tones or [0]) for tones in drawing.colours])
        colour = table[region, (rng.integers(0, 9999, count)[owner] % lengths[region])]
    colour *= (1 + rng.normal(0, 0.055, count))[owner][..., None]
    colour += (rng.normal(0, 3.5, (count, 3)))[owner]
    grain = cloud(regions.shape, 1, rng)
    veins = cloud(regions.shape, max(2, round(size / 7)), rng)
    colour *= (1 + 0.022 * grain + 0.03 * veins)[..., None]
    grey = colour.mean(-1, keepdims=True)
    colour += (grey * 0.6 + 62 - colour) * wear.fade
    gap = far > size * (0.5 - wear.joint / 2)
    if wear.cut:
        gap |= distance < max(1.0, size * wear.joint / 3)
    broad = cloud(regions.shape, max(4, regions.shape[0] // 14), rng)
    chance = wear.lost * np.exp(1.5 * broad[at[:, 1], at[:, 0]])
    lost = rng.random(count) < chance
    outer = middle == 0
    if wear.edge:
        rim = edge_distance((regions > 0).astype(int))[at[:, 1], at[:, 0]]
        lost |= rng.random(count) < wear.edge * np.exp(-rim / (size * 0.9))
    hole = lost[owner]
    keep = regions > 0
    keep &= ~outer[owner] | wear.cut
    crack = np.full(regions.shape, AWAY)
    if wear.cracks:
        sheet = Image.new("L", drawing.size, 0)
        pen = ImageDraw.Draw(sheet)
        for points, wide in wear.cracks:
            jagged = [points[0]]
            for (ax, ay), (bx, by) in pairwise(points):
                for k in range(1, 9):
                    jag = rng.normal(0, 0.035, 2) * (k < 8)
                    jagged.append((ax + (bx - ax) * k / 8 + jag[0], ay + (by - ay) * k / 8 + jag[1]))
            for a, b in pairwise(jagged):
                pen.line([drawing.spot(*a), drawing.spot(*b)], fill=255, width=max(1, round(wide * drawing.scale * rng.uniform(0.6, 1.4))))
        crack = np.where(np.asarray(sheet) > 0, 0.0, AWAY)
        hole |= crack < 1
    keep &= ~(hole & (rng.random(count) < (0.85 if wear.edge > 0.4 else 0.25))[owner]) & ~(crack < 1)
    bed = np.array(wear.mortar, float) * (1 + 0.07 * grain + 0.05 * veins)[..., None]
    colour = np.where((gap | hole)[..., None], bed, colour)
    dirt = np.clip(0.35 + 0.5 * broad + 0.16 * veins, 0, 1.6) * wear.dirt
    colour += (np.array((96, 86, 70)) - colour) * np.clip(dirt, 0, 0.93)[..., None]
    height = np.where(gap | hole, 0.0, 1.0) * np.clip((size * 0.5 - far) / (size * 0.16) + 0.3, 0, 1)
    height += np.where(gap | hole, 0, rng.normal(0, 0.1, count)[owner]) + 0.05 * grain
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.8
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.8
    lean = rng.normal(0, 0.035, (count, 2))[owner] * ~(gap | hole)[..., None]
    normals = np.stack((-dx + lean[..., 0], dy + lean[..., 1], np.ones_like(dx)), 2)
    normals /= np.linalg.norm(normals, axis=2, keepdims=True)
    rgba = np.dstack((np.clip(colour, 0, 255), np.where(keep, 255, 0)))
    return Image.fromarray(rgba.astype(np.uint8), "RGBA"), Image.fromarray(np.uint8((normals + 1) * 127.5), "RGB")


def pictures(name: str, colour: Image.Image, relief: Image.Image) -> dict[str, Image.Image]:
    half = relief.resize((relief.width // 2, relief.height // 2), Image.Resampling.LANCZOS)
    return {f"{name}.png": colour.quantize(192, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE), f"{name}-normal.png": half.quantize(64, dither=Image.Dither.NONE)}


def sheet(name: str, wide: float, deep: float) -> bytes:
    """The picture lies LIFT above the floor; a sliver at each corner reaches down to it, so the model has a height."""
    x, z = wide / 2, deep / 2
    corners = [(-x, -z), (x, -z), (x, z), (-x, z)]
    spots, lies, faces = [(a, LIFT, b) for a, b in corners], [(0, 0), (1, 0), (1, 1), (0, 1)], [(0, 3, 2), (0, 2, 1)]
    for at, (a, b) in enumerate(corners):
        first = len(spots)
        spots += [(a, 0.0, b), (a - math.copysign(LIFT, a), LIFT, b)]
        lies += [lies[at]] * 2
        faces.append((at, first, first + 1) if a * b < 0 else (at, first + 1, first))
    points = np.array(spots, "<f4")
    blocks = [("POSITION", points, 5126, "VEC3", {"min": points.min(0).tolist(), "max": points.max(0).tolist()}),
              ("NORMAL", np.tile(np.array((0, 1, 0), "<f4"), (len(points), 1)), 5126, "VEC3", {}),
              ("TEXCOORD_0", np.array(lies, "<f4"), 5126, "VEC2", {}), ("", np.array(faces, "<u4").ravel(), 5125, "SCALAR", {})]
    look = {"name": name, "alphaMode": "MASK", "alphaCutoff": 0.5, "normalTexture": {"index": 1, "scale": 0.8},
            "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.82}}
    return packed(name, blocks, look, {"images": [{"uri": f"{name}.png"}, {"uri": f"{name}-normal.png"}], "textures": [{"source": i, "sampler": 0} for i in range(2)],
                                       "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}]})
