"""A secondary road of the map is a whole, narrow line on every far level, and keeps its look on the near ones (BAKE.186):
the land shader's own road functions are worked out over the baked classes and over a made-up road one class texel wide.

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

from bake.far import far_levels

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHADER = os.path.join(ROOT, "bake/land_painter/world_terrain_body.gdshaderinc")
WORLD = os.path.join(ROOT, "data", "world")
CLASS_UNITS = 8.0
FAR_TEXELS = (2, 8, 32)
NEAR_TEXEL = 0.5
NEAR_LIMITS = (0.3, 0.6)
READER = os.path.join(ROOT, "src/runtime/world/shaders/land_shell.gdshaderinc")
ATLAS_ROAD = re.compile(r"smoothstep\(([\d.]+), ([\d.]+), atlas_road\)")
GAPS_AT_MOST = 0.01
WIDTH_AT_MOST = {2: 10.0, 8: 14.0, 32: 40.0}
STEP_IN_WIDTH_AT_MOST = 2.0
CONSTANT = re.compile(r"^const float (\w+) = ([\d.]+);$", re.M)
LINE = re.compile(r"\b(?:float|int)\s+(\w+)\s*=\s*([^;]+);")
RETURN = re.compile(r"\breturn\s+([^;]+);")
TURNS = np.arange(8) * np.pi / 8


def smoothstep(low, high, value):
    t = np.clip((value - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def shader_code():
    with open(SHADER, encoding="utf-8") as handle:
        return handle.read()


def half_drawn():
    """The road share the atlas draws at half its strength: below it a road counts as gone."""
    with open(READER, encoding="utf-8") as handle:
        low, high = ATLAS_ROAD.search(handle.read()).groups()
    return (float(low) + float(high)) / 2.0


SEEN = half_drawn()


def baked_classes():
    with open(os.path.join(WORLD, "world.json"), encoding="utf-8") as handle:
        row = json.load(handle)["classes"]
    with open(os.path.join(WORLD, row["file"]), "rb") as handle:
        texels = np.frombuffer(zlib.decompress(handle.read()), np.uint8)
    return texels.reshape(row["height"], row["width"], 4).astype(np.float32) / 255.0


def run(code, name, *given, **uniforms):
    """Evaluate a shader function consisting of scalar declarations and one return expression."""
    found = re.search(r"\b(?:float|int|vec3)\s+%s\s*\(([^)]*)\)\s*\{([^{}]*)\}" % re.escape(name), code, re.M | re.S)
    if not found:
        raise AssertionError("the land shader has no %s()" % name)
    names = {word: float(value) for word, value in CONSTANT.findall(code)}
    names.update(smoothstep=smoothstep, min=np.minimum, max=np.maximum, floor=np.floor, int=int, float=float)
    names.update(uniforms)
    names.update(zip((word.split()[-1] for word in found.group(1).split(",")), given, strict=True))
    for word, expression in LINE.findall(found.group(2)):
        names[word] = eval(expression, {"__builtins__": {}}, names)
    return eval(RETURN.search(found.group(2)).group(1), {"__builtins__": {}}, names)


def constant(code, name):
    return float(dict(CONSTANT.findall(code))[name])


def bilinear(image, rows, columns):
    top, left = np.floor(rows).astype(int), np.floor(columns).astype(int)
    down, right = rows - top, columns - left

    def at(row, column):
        return image[np.clip(row, 0, image.shape[0] - 1), np.clip(column, 0, image.shape[1] - 1)]
    return ((at(top, left) * (1 - right) + at(top, left + 1) * right) * (1 - down)
            + (at(top + 1, left) * (1 - right) + at(top + 1, left + 1) * right) * down)


class Drawn:
    """The road share the shader draws on one level; places are units from the classes' corner, down and right."""

    def __init__(self, code, classes, texel):
        self.code, self.texel, self.image, self.size = code, texel, classes, CLASS_UNITS
        while self.size < texel:
            high, wide = self.image.shape[0] // 2, self.image.shape[1] // 2
            self.image = self.image[:high * 2, :wide * 2].reshape(high, 2, wide, 2).mean((1, 3))
            self.size *= 2

    def mapped(self, down, right):
        return bilinear(self.image, down / self.size - 0.5, right / self.size - 0.5)

    def at(self, down, right):
        here = self.mapped(down, right)
        if self.texel <= constant(self.code, "FAR_ROAD_TEXEL"):
            return run(self.code, "near_road", here)
        reach = max(constant(self.code, "FAR_ROAD_REACH"), self.texel)
        crest = here
        for turn in np.arange(8) * np.pi / 4:
            crest = np.maximum(crest, self.mapped(down + np.sin(turn) * reach, right + np.cos(turn) * reach))
        return run(self.code, "far_road", here, crest, float(self.texel))

    def seen(self, down, right):
        if self.texel <= constant(self.code, "FAR_ROAD_TEXEL"):
            return self.at(down, right)
        rows, columns = down / self.texel - 0.5, right / self.texel - 0.5
        top, left = np.floor(rows), np.floor(columns)
        low, across = rows - top, columns - left
        corners = [self.at((top + row + 0.5) * self.texel, (left + column + 0.5) * self.texel) for row in (0, 1) for column in (0, 1)]
        return (corners[0] * (1 - across) + corners[1] * across) * (1 - low) + (corners[2] * (1 - across) + corners[3] * across) * low

    def strongest(self, down, right):
        reach = max(4.0, self.texel / 2.0)
        best, best_down, best_right = self.seen(down, right), down, right
        for away in (0.5 * reach, reach):
            for turn in np.concatenate((TURNS, TURNS + np.pi)):
                there = down + np.sin(turn) * away, right + np.cos(turn) * away
                value = self.seen(*there)
                better = value > best + 1e-6
                best, best_down, best_right = (np.where(better, new, old) for new, old in
                                               ((value, best), (there[0], best_down), (there[1], best_right)))
        return best, best_down, best_right

    def gaps(self, down, right):
        return float((self.strongest(down, right)[0] < SEEN).mean())

    def width(self, down, right):
        """The middle of the shortest chords, in units, over the places where a road is seen."""
        best, down, right = self.strongest(down, right)
        down, right = down[best >= SEEN], right[best >= SEEN]
        step, shortest = max(0.5, self.texel / 8.0), np.full(len(down), np.inf)
        for turn in TURNS:
            steps = np.ones(len(down))
            for side in (1, -1):
                still = np.ones(len(down), bool)
                for away in range(1, 40):
                    still &= self.seen(down + side * away * step * np.sin(turn), right + side * away * step * np.cos(turn)) >= SEEN
                    if not still.any():
                        break
                    steps += still
            shortest = np.minimum(shortest, steps * step)
        return float(np.median(shortest))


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
    rows = np.round(20 + slope * (columns - 16)).astype(int)
    drawn[rows, columns] = 1.0
    places = np.arange(128)[:, None] + 0.5, np.arange(128)[None, :] + 0.5
    return bilinear(drawn, *np.broadcast_arrays(*places)), (rows + 0.5) * CLASS_UNITS, (columns + 0.5) * CLASS_UNITS


@functools.lru_cache(None)
def baked_roads():
    classes = baked_classes()
    rows, columns = np.nonzero(ridge_of(classes[..., 3], classes[..., 2]))
    return classes[..., 3], (rows + 0.5) * CLASS_UNITS, (columns + 0.5) * CLASS_UNITS


class FarRoads(unittest.TestCase):
    def test_a_near_level_draws_a_road_by_the_shares_it_always_had(self):
        code, share = shader_code(), np.linspace(0.0, 1.0, 101)
        np.testing.assert_allclose(run(code, "near_road", share), smoothstep(*NEAR_LIMITS, share))
        for level in far_levels.LEVELS:
            self.assertGreater(level["texel"], constant(code, "FAR_ROAD_TEXEL"))
        threshold = constant(code, "FAR_ROAD_TEXEL")
        faint = np.full((4, 4), 0.25)
        for texel in (NEAR_TEXEL, threshold):
            self.assertEqual(Drawn(code, faint, texel).at(8.0, 8.0), 0.0)
        self.assertGreater(Drawn(code, faint, np.nextafter(threshold, np.inf)).at(8.0, 8.0), 0.9)

    def test_a_road_one_texel_wide_has_no_gap_on_any_level(self):
        for slope in (0.0, 0.3, 0.7):
            road, down, right = made_up_road(slope)
            for texel in FAR_TEXELS:
                with self.subTest(slope=slope, texel=texel):
                    self.assertEqual(Drawn(shader_code(), road, texel).gaps(down, right), 0.0)

    def test_the_baked_roads_are_whole_and_narrow_on_every_level(self):
        road, down, right = baked_roads()
        self.assertGreater(len(down), 1000)
        some = slice(None, None, len(down) // 1000)
        near = Drawn(shader_code(), road, NEAR_TEXEL).width(down[some], right[some])
        for texel in FAR_TEXELS:
            with self.subTest(texel=texel):
                level = Drawn(shader_code(), road, texel)
                self.assertLessEqual(level.gaps(down, right), GAPS_AT_MOST)
                width = level.width(down[some], right[some])
                self.assertLessEqual(width, WIDTH_AT_MOST[texel])
                if texel == FAR_TEXELS[0]:
                    self.assertLessEqual(abs(width - near), STEP_IN_WIDTH_AT_MOST)

    def test_ground_away_from_a_road_stays_bare(self):
        road, down, right = made_up_road(0.0)
        for texel in FAR_TEXELS:
            with self.subTest(texel=texel):
                beyond = down + 2.5 * max(CLASS_UNITS, texel)
                self.assertEqual(float(Drawn(shader_code(), road, texel).at(beyond, right).max()), 0.0)

    def test_a_tile_is_keyed_by_the_classes_its_roads_look_at(self):
        self.assertEqual(far_levels.ROAD_CREST, constant(shader_code(), "FAR_ROAD_REACH"))
        classes = types.SimpleNamespace(per_cell=2, array=np.zeros((1244, 2644, 4), np.uint8))
        for level in far_levels.LEVELS:
            unit = far_levels.CELL / classes.per_cell
            read = far_levels.CLASS_WANDER + far_levels.mip_reach(
                unit, far_levels.implicit_lod(unit, level["texel"], far_levels.CLASS_WANDER_STEP), classes.array.shape[:2])
            self.assertGreaterEqual(far_levels.reaches(level, {"classes": classes})["classes"],
                                    read + max(constant(shader_code(), "FAR_ROAD_REACH"), level["texel"]))


if __name__ == "__main__":
    unittest.main()
