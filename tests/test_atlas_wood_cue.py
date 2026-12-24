"""The atlas cues read baked sRGB colours: wood, grass and pale dry ground (FEAT.626). Water is a marsh's or open by the share
the land shader writes beside it, never by its colour (BAKE.186): the shares are worked out over the map's rooms with both
shaders' own lines, a level's texels at a time, rivers winning over the marsh they run through.

    python3 -m unittest tests.test_atlas_wood_cue
"""
# reads: world
import functools
import json
import os
import re
import types
import unittest

import numpy as np

from bake.shared import mapxml
from tests import test_far_roads as land

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORLD = os.path.join(ROOT, "data", "world")
SHADER = os.path.join(ROOT, "src/runtime/world/shaders/world_terrain_sampled_body.gdshaderinc")
KINDS = os.path.join(ROOT, "src/shared/map/height/ground_kinds.gd")
TABLE = os.path.join(ROOT, "src/shared/map/ground_table.gd")
LUMA = (0.2126, 0.7152, 0.0722)
WOODS_LINE = re.compile(r"float woods = ([^;]+);")
STEP = re.compile(r"smoothstep\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(\w+)\s*\)")
WET_LINES = re.compile(r"^\t(?:float )?(\w+) = ([^;]+);$", re.M)
PULL = re.compile(r"kind == 5 \? 1\.0 - marsh : (mix\(.+\));$", re.M)
BAKED_WOOD = (64, 79, 64)
PALE_DRY = (123, 121, 107)
LEVEL_GRASS = (99, 110, 66)
CELL = 16.0
LEVELS = (2, 8, 32)
RIVER_GREEN_AT_MOST = {2: 0.05, 8: 0.1, 32: 0.3}
MIDGEWATER_AT_LEAST = {2: 0.75, 8: 0.75, 32: 0.6}
smoothstep = land.smoothstep


def wood_cue(code, rgb):
    expression = WOODS_LINE.search(code).group(1)
    red, green, blue = (channel / 255.0 for channel in rgb)
    names = {
        "lightness": red * LUMA[0] + green * LUMA[1] + blue * LUMA[2],
        "yellow": green - blue,
        "ruddy": red - green,
        "atlas_marsh": 0.0,
    }
    expression = STEP.sub(lambda m: repr(float(smoothstep(float(m.group(1)), float(m.group(2)), names[m.group(3)]))), expression)
    return float(eval(expression, {"__builtins__": {}}, names))


def shader_code():
    with open(SHADER, encoding="utf-8") as handle:
        return handle.read()


@functools.lru_cache(None)
def wet_lines(code):
    body = code[code.index("vec3 atlas_colour("):]
    lines = []
    for name, expression in WET_LINES.findall(body[:body.index("\n}")]):
        lines.append((name, compile(expression, name, "eval")))
        if name == "atlas_marsh":
            return lines
    raise AssertionError("atlas_colour() sets no atlas_marsh")


def wet_cues(code, rgb, water, opened, marsh):
    names = {
        "atlas_base": types.SimpleNamespace(r=rgb[0], g=rgb[1], b=rgb[2]),
        "COVER_LUMA": LUMA,
        "atlas_water": water,
        "atlas_open": opened,
        "atlas_marsh": marsh,
        "smoothstep": smoothstep,
        "max": np.maximum,
        "dot": lambda colour, weights: colour.r * weights[0] + colour.g * weights[1] + colour.b * weights[2],
    }
    for name, expression in wet_lines(code):
        names[name] = eval(expression, {"__builtins__": {}}, names)
    return names


def share_given(code, name, cover):
    """What fragment() hands atlas_colour() as `name` where the baked cover reads `cover`."""
    words = [word.split()[-1] for word in re.search(r"vec3 atlas_colour\(([^)]*)\)", code).group(1).split(",")]
    call = code[code.index("atlas_colour(", code.index("void fragment()")) + len("atlas_colour("):]
    given, depth = [""], 0
    for letter in call:
        if letter == ")" and depth == 0:
            break
        depth += (letter == "(") - (letter == ")")
        if letter == "," and depth == 0:
            given.append("")
        else:
            given[-1] += letter
    names = {"baked_cover": types.SimpleNamespace(**dict(zip("rgba", cover, strict=True))), "max": max, "min": min}
    return float(eval(given[words.index(name)].strip(), {"__builtins__": {}}, names))


def room_share(code, kind, marsh, texel):
    """room_open_water(): the open share one watery room of the raster gives a texel."""
    pull = PULL.search(code)
    if not pull:
        raise AssertionError("the land shader gives a river no pull over a marsh")
    names = {word: float(value) for word, value in land.CONSTANT.findall(code)}
    names.update(smoothstep=smoothstep, mix=lambda low, high, share: low + (high - low) * share, texel=float(texel))
    return np.where(kind == 5, 1.0 - marsh, eval(pull.group(1), {"__builtins__": {}}, names))


@unittest.skipUnless(os.path.exists(os.path.join(WORLD, "classes.bin")) and os.path.exists(os.path.join(WORLD, "surface.json")), "no baked world")
class AtlasWaterOfTheMap(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(WORLD, "surface.json"), encoding="utf-8") as handle:
            plates = json.load(handle)["plates"]
        with open(os.path.join(WORLD, "heights.json"), encoding="utf-8") as handle:
            marshes = json.load(handle)["marshiness"]
        with open(os.path.join(WORLD, "world.json"), encoding="utf-8") as handle:
            grid = json.load(handle)["box"]
        with open(KINDS, encoding="utf-8") as handle:
            types_of = json.loads(re.search(r"const TYPES: Dictionary = (\{[^}]+\})", handle.read()).group(1))
        cls.west, cls.north = grid["west"], grid["north"]
        cls.classes = land.baked_classes()[..., 2]
        shape = cls.classes.shape[0] // 2, cls.classes.shape[1] // 2
        cls.kind, cls.marsh, cls.rooms = np.full(shape, -1), np.zeros(shape), {}
        for room, row in mapxml.read_map(mapxml.default_map()).items():
            plate = plates.get(str(room))
            if not plate:
                continue
            down, right = cls.north - round(plate["c"][1]), round(plate["c"][0]) - cls.west
            if 0 <= down < shape[0] and 0 <= right < shape[1]:
                cls.kind[down, right] = types_of.get(row["terrain"], 0)
                cls.marsh[down, right] = marshes.get(str(room), 0.0)
                cls.rooms[room] = (row["name"], row["terrain"], plate["c"])

    @classmethod
    def green(cls, texel, rows, columns):
        """How green a marsh's water makes these texels of the level."""
        code = land.shader_code()
        down, right = (rows + 0.5) * texel, (columns + 0.5) * texel
        line = smoothstep(0.5, 0.7, land.Drawn(code, cls.classes, texel).mapped(down, right))
        down, right = down / CELL, right / CELL
        corner_down, corner_right = np.floor(down + 0.5), np.floor(right + 0.5)
        soft = 0.08 + np.hypot(texel, texel) / CELL * 1.5
        four = [(np.hypot(np.maximum(-south * (down - corner_down), 0.0), np.maximum(-east * (right - corner_right), 0.0)),
                 np.floor(corner_down + south * 0.5).astype(int), np.floor(corner_right + east * 0.5).astype(int))
                for south in (-1, 1) for east in (-1, 1)]
        nearest = np.minimum.reduce([reach for reach, _row, _column in four])
        total = rooms = wet = blue = 0.0
        for reach, row, column in four:
            weight = 1.0 / (1.0 + ((reach - nearest) / soft) ** 4)
            inside = (row >= 0) & (column >= 0) & (row < cls.kind.shape[0]) & (column < cls.kind.shape[1])
            place = np.clip(row, 0, cls.kind.shape[0] - 1), np.clip(column, 0, cls.kind.shape[1] - 1)
            kind = np.where(inside, cls.kind[place], -1)
            watery = weight * ((kind >= 4) & (kind <= 6))
            total, rooms, wet = total + weight, rooms + weight * (kind >= 0), wet + watery
            blue = blue + watery * room_share(code, kind, cls.marsh[place], texel)
        share, most = rooms / total, np.maximum(rooms, 1e-9)
        line = line * (1.0 - share)
        water = np.maximum(line, share * wet / most)
        opened = np.maximum(line, share * np.minimum(blue / most, wet / most))
        return wet_cues(shader_code(), (0.4, 0.45, 0.4), water, opened, 0.0)["wet"]

    def greens(self, texel, name, terrain):
        places = np.array([row[2] for row in self.rooms.values() if name in row[0] and row[1] in terrain])
        self.assertGreater(len(places), 5, name)
        rows = ((self.north + 0.5 - places[:, 1]) * CELL / texel).astype(int)
        columns = ((places[:, 0] - self.west + 0.5) * CELL / texel).astype(int)
        around = np.arange(-1, 2)
        return self.green(texel, rows[:, None, None] + around[:, None], columns[:, None, None] + around).mean((1, 2))

    def test_rivers_beside_a_marsh_stay_open_water_on_every_level(self):
        for texel in LEVELS:
            for name in ("Gladden", "Greyflood", "Celebrant", "Brandywine", "Bruinen", "Wide Lake"):
                greens = self.greens(texel, name, ("WATER", "RAPIDS"))
                self.assertEqual(int((greens > 0.5).sum()), 0, "%s, %d units a texel" % (name, texel))
                self.assertLess(greens.mean(), RIVER_GREEN_AT_MOST[texel], "%s, %d units a texel" % (name, texel))

    def test_no_water_room_of_the_map_reads_as_marsh_on_the_fine_level(self):
        self.assertEqual(int((self.greens(2, "", ("WATER", "RAPIDS")) > 0.5).sum()), 0)

    def test_the_midgewater_reads_as_marsh_on_every_level(self):
        for texel in LEVELS:
            greens = self.greens(texel, "Midgewater Marshes", ("SHALLOW",))
            self.assertGreater((greens > 0.5).mean(), MIDGEWATER_AT_LEAST[texel], "%d units a texel" % texel)


class AtlasWaterShare(unittest.TestCase):
    def test_the_colour_of_the_land_never_says_what_water_is(self):
        code = shader_code()
        for colour in (BAKED_WOOD, PALE_DRY, LEVEL_GRASS, (60, 90, 140)):
            rgb = [channel / 255.0 for channel in colour]
            for water in (0.1, 0.5, 1.0):
                self.assertEqual(wet_cues(code, rgb, water, water, 0.0)["wet"], 0.0, colour)
                marsh = wet_cues(code, rgb, water, 0.0, 0.0)
                self.assertEqual(marsh["wet"], marsh["covered"], colour)

    def test_the_game_reads_the_open_share_the_far_tiles_hold(self):
        code = shader_code()
        rgb = [channel / 255.0 for channel in LEVEL_GRASS]
        greens = [float(wet_cues(code, rgb, 1.0, share_given(code, "atlas_open", (1.0, 0.0, 1.0, alpha)), 0.0)["wet"]) for alpha in (0.0, 1.0)]
        self.assertGreater(greens[0], 0.9, "water with no open share is a marsh")
        self.assertEqual(greens[1], 0.0, "open water is none")

    def test_the_raster_s_byte_carries_a_shallow_s_marshiness_to_the_shader(self):
        code = land.shader_code()
        with open(TABLE, encoding="utf-8") as handle:
            steps = int(re.search(r"const MARSH_STEPS: int = (\d+)", handle.read()).group(1))
        numbers = {word: float(value) for word, value in land.CONSTANT.findall(code)}
        self.assertEqual(numbers["ROOM_MARSH_STEPS"], steps)
        self.assertLess(steps, numbers["ROOM_KIND_STEP"] / 2.0, "a marsh's tenths would read as the next kind")

    def test_a_river_room_pulls_more_than_its_own_share_and_a_marsh_gives_none(self):
        code = land.shader_code()
        for texel in LEVELS:
            self.assertGreater(float(room_share(code, 4, 0.0, texel)), 1.0)
            self.assertEqual(float(room_share(code, 5, 1.0, texel)), 0.0)
            self.assertEqual(float(room_share(code, 5, 0.0, texel)), 1.0)


class AtlasWoodCue(unittest.TestCase):
    def test_baked_wood_is_wood_and_level_grass_is_not(self):
        code = shader_code()
        self.assertGreater(wood_cue(code, BAKED_WOOD), 0.5)
        self.assertLess(wood_cue(code, LEVEL_GRASS), 0.1)

    def test_pale_dry_ground_in_a_drawn_marsh_takes_no_marsh_tint(self):
        pale = [channel / 255.0 for channel in PALE_DRY]
        self.assertLess(wet_cues(shader_code(), pale, 0.0, 0.0, 1.0)["atlas_marsh"], 0.1)

    def test_linear_limits_would_miss_baked_wood(self):
        linear = "float woods = smoothstep(0.0, 0.065, yellow) * (1.0 - smoothstep(0.01, 0.09, ruddy)) * (1.0 - smoothstep(0.045, 0.19, lightness));"
        self.assertLess(wood_cue(linear, BAKED_WOOD), 0.5)


if __name__ == "__main__":
    unittest.main()
