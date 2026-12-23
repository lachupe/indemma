"""A secondary road of the map is a whole line on every far level (BAKE.186): the land shader's own road lines are worked
out over the baked classes and over a made-up road one class texel wide.

    python3 -m unittest tests.test_far_roads
"""
# reads: world
import functools
import json
import os
import re
import types
import unittest
import zlib

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHADER = os.path.join(ROOT, "src/shared/world/shaders/world_terrain_body.gdshaderinc")
WORLD = os.path.join(ROOT, "data", "world")
CLASS_UNITS = 8.0
FAR_TEXELS = (2, 8, 32)
SEEN = 0.25
GAPS_AT_MOST = 0.02
CONSTANT = re.compile(r"^const float (\w+) = ([\d.]+);$", re.M)
ROAD_LINE = re.compile(r"^\tfloat (road_thin|road_class) = ([^;]+);$", re.M)


def smoothstep(low, high, value):
    t = np.clip((value - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def shader_code():
    with open(SHADER, encoding="utf-8") as handle:
        return handle.read()


def baked_classes():
    with open(os.path.join(WORLD, "world.json"), encoding="utf-8") as handle:
        row = json.load(handle)["classes"]
    with open(os.path.join(WORLD, row["file"]), "rb") as handle:
        texels = np.frombuffer(zlib.decompress(handle.read()), np.uint8)
    return texels.reshape(row["height"], row["width"], 4).astype(np.float32) / 255.0


def road_drawn(code, share, texel):
    names = {name: float(value) for name, value in CONSTANT.findall(code)}
    names.update(smoothstep=smoothstep, sqrt=np.sqrt, min=np.minimum, max=np.maximum, road_pixel=float(texel),
                 kind=types.SimpleNamespace(a=share))
    lines = ROAD_LINE.findall(code)
    if [name for name, _ in lines] != ["road_thin", "road_class"]:
        raise AssertionError("the land shader's road lines moved: %s" % lines)
    for name, expression in lines:
        names[name] = eval(expression, {"__builtins__": {}}, names)
    return names["road_class"]


def bilinear(image, rows, columns):
    top, left = np.floor(rows).astype(int), np.floor(columns).astype(int)
    down, right = (rows - top)[:, None], (columns - left)[None, :]

    def at(row, column):
        return image[np.clip(row, 0, image.shape[0] - 1)][:, np.clip(column, 0, image.shape[1] - 1)]
    return ((at(top, left) * (1 - right) + at(top, left + 1) * right) * (1 - down)
            + (at(top + 1, left) * (1 - right) + at(top + 1, left + 1) * right) * down)


def on_level(classes, texel):
    image, size = classes, CLASS_UNITS
    while size < texel:
        high, wide = image.shape[0] // 2, image.shape[1] // 2
        image = image[:high * 2, :wide * 2].reshape(high, 2, wide, 2).mean((1, 3))
        size *= 2
    rows, columns = (np.arange(int(edge * CLASS_UNITS / texel)) for edge in classes.shape)
    return bilinear(image, (rows + 0.5) * texel / size - 0.5, (columns + 0.5) * texel / size - 0.5)


def widest_near(image):
    padded = np.pad(image, 1)
    high, wide = image.shape
    return functools.reduce(np.maximum, (padded[row:row + high, column:column + wide] for row in range(3) for column in range(3)))


def gaps(code, classes, ridge, texel):
    drawn = widest_near(road_drawn(code, on_level(classes, texel), texel))
    rows, columns = (np.minimum(((at + 0.5) * CLASS_UNITS / texel).astype(int), edge - 1)
                     for at, edge in zip(np.nonzero(ridge), drawn.shape))
    return float((drawn[rows, columns] < SEEN).mean())


def ridge_of(road, water):
    padded = np.pad(road, 1)
    high, wide = road.shape

    def beside(row, column):
        return padded[1 + row:1 + row + high, 1 + column:1 + column + wide]
    ridge = np.zeros(road.shape, bool)
    for row, column in ((0, 1), (1, 0), (1, 1), (1, -1)):
        ridge |= (road >= beside(row, column)) & (road >= beside(-row, -column))
    return ridge & (road > 0.12) & (water < 0.05)


def made_up_road(slope):
    drawn = np.zeros((128, 128))
    columns = np.arange(16, 112)
    drawn[np.round(20 + slope * (columns - 16)).astype(int), columns] = 1.0
    bent = bilinear(drawn, np.arange(128) + 0.5, np.arange(128) + 0.5)
    ridge = np.zeros(drawn.shape, bool)
    ridge[np.round(20 + slope * (columns - 16)).astype(int), columns] = True
    return bent, ridge


class FarRoads(unittest.TestCase):
    def test_a_road_one_texel_wide_has_no_gap_on_any_level(self):
        code = shader_code()
        for slope in (0.0, 0.3, 0.7):
            road, ridge = made_up_road(slope)
            for texel in FAR_TEXELS:
                with self.subTest(slope=slope, texel=texel):
                    self.assertEqual(gaps(code, road, ridge, texel), 0.0)

    def test_the_baked_roads_are_whole_on_every_level(self):
        code = shader_code()
        classes = baked_classes()
        road, ridge = classes[..., 3], ridge_of(classes[..., 3], classes[..., 2])
        self.assertGreater(int(ridge.sum()), 0)
        for texel in FAR_TEXELS:
            with self.subTest(texel=texel):
                self.assertLessEqual(gaps(code, road, ridge, texel), GAPS_AT_MOST)

    def test_ground_away_from_a_road_stays_bare(self):
        code = shader_code()
        road, _ = made_up_road(0.0)
        for texel in FAR_TEXELS:
            with self.subTest(texel=texel):
                drawn = road_drawn(code, on_level(road, texel), texel)
                beyond = int((20 + 1 + 2 * max(1.0, texel / CLASS_UNITS)) * CLASS_UNITS / texel) + 1
                self.assertEqual(float(drawn[beyond:].max()), 0.0)


if __name__ == "__main__":
    unittest.main()
