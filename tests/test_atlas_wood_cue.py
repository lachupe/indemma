"""The atlas cues read baked sRGB colours: wood, grass and pale dry ground (FEAT.626). The land shader takes water for a
marsh only in marsh country, and the painter gives each room of water its share, rivers winning over the marsh they run
through (BAKE.186): both are worked out with the shaders' own lines.

    python3 -m unittest tests.test_atlas_wood_cue
"""
import functools
import os
import re
import types
import unittest

import numpy as np

from tests import test_far_roads as land

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHADER = os.path.join(ROOT, "src/runtime/world/shaders/land_shell.gdshaderinc")
TABLE = os.path.join(ROOT, "src/shared/map/ground_table.gd")
LUMA = (0.2126, 0.7152, 0.0722)
WOODS_LINE = re.compile(r"float woods = ([^;]+);")
STEP = re.compile(r"smoothstep\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(\w+)\s*\)")
WET_LINES = re.compile(r"^\t(?:float )?(\w+) = ([^;]+);$", re.M)
PULL = re.compile(r"kind == 5 \? 1\.0 - marsh : (mix\(.+\));$", re.M)
BAKED_WOOD = (64, 79, 64)
PALE_DRY = (123, 121, 107)
LEVEL_GRASS = (99, 110, 66)
BLUE_WATER = (60, 90, 140)
LEVELS = (2, 8, 32)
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


def wet_cues(code, rgb, water, marsh, marshland):
    names = {
        "atlas_base": types.SimpleNamespace(r=rgb[0], g=rgb[1], b=rgb[2]),
        "COVER_LUMA": LUMA,
        "atlas_water": water,
        "atlas_marsh": marsh,
        "marshland": marshland,
        "fine": 0.0,
        "smoothstep": smoothstep,
        "max": np.maximum,
        "dot": lambda colour, weights: colour.r * weights[0] + colour.g * weights[1] + colour.b * weights[2],
    }
    for name, expression in wet_lines(code):
        names[name] = eval(expression, {"__builtins__": {}}, names)
    return names


def room_share(code, kind, marsh, texel):
    """room_open_water(): the open share one watery room of the raster gives a texel."""
    pull = PULL.search(code)
    if not pull:
        raise AssertionError("the land shader gives a river no pull over a marsh")
    names = {word: float(value) for word, value in land.CONSTANT.findall(code)}
    names.update(smoothstep=smoothstep, mix=lambda low, high, share: low + (high - low) * share, texel=float(texel))
    return np.where(kind == 5, 1.0 - marsh, eval(pull.group(1), {"__builtins__": {}}, names))


class AtlasWaterShare(unittest.TestCase):
    def test_sheet_tint_interpolates_between_open_water_and_marsh(self):
        with open(os.path.join(os.path.dirname(SHADER), "atlas_tones.gdshaderinc"), encoding="utf-8") as handle:
            code = handle.read()
        original = np.array([0.24, 0.42, 0.6])
        water = np.array([0.05, 0.15, 0.33])
        wet = np.array([0.75, 1.15, 1.0])
        env = {"ATLAS_WATER": water, "ATLAS_MARSH": wet, "mix": lambda a, b, weight: a + (b - a) * weight}
        env["atlas_open_water"] = lambda colour: land.run(code, "atlas_open_water", colour, **env)
        env["atlas_wetland"] = lambda light, share: land.run(code, "atlas_wetland", light, share, **env)
        open_water, halfway, marsh = [land.run(code, "atlas_sheet", original, share, **env) for share in (0.0, 0.5, 1.0)]
        self.assertLess(np.linalg.norm(open_water - water), np.linalg.norm(open_water - original))
        self.assertGreater(marsh[1], open_water[1])
        np.testing.assert_allclose(halfway, (open_water + marsh) / 2)

    def test_outside_marsh_country_no_colour_makes_water_a_marsh(self):
        code = shader_code()
        for colour in (BAKED_WOOD, PALE_DRY, LEVEL_GRASS, BLUE_WATER):
            rgb = [channel / 255.0 for channel in colour]
            for water in (0.1, 0.5, 1.0):
                self.assertEqual(wet_cues(code, rgb, water, 0.0, 0.0)["wet"], 0.0, colour)

    def test_in_marsh_country_green_water_is_marsh_and_blue_water_is_open(self):
        code = shader_code()
        green = wet_cues(code, [channel / 255.0 for channel in LEVEL_GRASS], 1.0, 0.0, 1.0)
        self.assertGreater(green["wet"], 0.9)
        self.assertEqual(wet_cues(code, [channel / 255.0 for channel in BLUE_WATER], 1.0, 0.0, 1.0)["wet"], 0.0)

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
        self.assertLess(wet_cues(shader_code(), pale, 0.0, 1.0, 1.0)["atlas_marsh"], 0.1)

    def test_linear_limits_would_miss_baked_wood(self):
        linear = "float woods = smoothstep(0.0, 0.065, yellow) * (1.0 - smoothstep(0.01, 0.09, ruddy)) * (1.0 - smoothstep(0.045, 0.19, lightness));"
        self.assertLess(wood_cue(linear, BAKED_WOOD), 0.5)


if __name__ == "__main__":
    unittest.main()
