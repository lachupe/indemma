"""The atlas cues read baked sRGB colours: wood, grass, open water and marsh (FEAT.626).

    python3 -m unittest tests.test_atlas_wood_cue
"""
import os
import re
import types
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHADER = os.path.join(ROOT, "src/runtime/world/shaders/world_terrain_sampled_body.gdshaderinc")
LUMA = (0.2126, 0.7152, 0.0722)
WOODS_LINE = re.compile(r"float woods = ([^;]+);")
STEP = re.compile(r"smoothstep\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(\w+)\s*\)")
BLUENESS_LINE = re.compile(r"float blueness = ([^;]+);")
OPEN_LINE = re.compile(r"float open_water = ([^;]+);")
MARSH_LINE = re.compile(r"atlas_marsh = ([^;]+);")
BAKED_WOOD = (64, 79, 64)
RIVER_ROOM = (74, 81, 74)
RIVER_DRAWN = (33, 46, 43)
MARSH_ROOM = (74, 83, 62)
PALE_DRY = (123, 121, 107)
LEVEL_GRASS = (99, 110, 66)


def smoothstep(low, high, value):
    t = min(1.0, max(0.0, (value - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


def wood_cue(code, rgb):
    expression = WOODS_LINE.search(code).group(1)
    red, green, blue = (channel / 255.0 for channel in rgb)
    names = {
        "lightness": red * LUMA[0] + green * LUMA[1] + blue * LUMA[2],
        "yellow": green - blue,
        "ruddy": red - green,
        "atlas_marsh": 0.0,
    }
    expression = STEP.sub(lambda m: repr(smoothstep(float(m.group(1)), float(m.group(2)), names[m.group(3)])), expression)
    return eval(expression, {"__builtins__": {}}, names)


def evaluate(expression, names):
    expression = STEP.sub(lambda m: repr(smoothstep(float(m.group(1)), float(m.group(2)), names[m.group(3)])), expression)
    return eval(expression, {"__builtins__": {}, "max": max}, names)


def wet_cues(code, rgb, water, marsh):
    red, green, blue = (channel / 255.0 for channel in rgb)
    names = {
        "atlas_base": types.SimpleNamespace(r=red, g=green, b=blue),
        "lightness": red * LUMA[0] + green * LUMA[1] + blue * LUMA[2],
        "atlas_water": water,
        "atlas_marsh": marsh,
    }
    names["blueness"] = evaluate(BLUENESS_LINE.search(code).group(1), names)
    open_water = evaluate(OPEN_LINE.search(code).group(1), names)
    names["wet"] = water * (1.0 - open_water)
    return open_water, evaluate(MARSH_LINE.search(code).group(1), names)


class AtlasWoodCue(unittest.TestCase):
    def test_baked_wood_is_wood_and_level_grass_is_not(self):
        with open(SHADER, encoding="utf-8") as handle:
            code = handle.read()
        self.assertGreater(wood_cue(code, BAKED_WOOD), 0.5)
        self.assertLess(wood_cue(code, LEVEL_GRASS), 0.1)

    def test_rivers_are_open_water_and_marsh_rooms_are_not(self):
        with open(SHADER, encoding="utf-8") as handle:
            code = handle.read()
        for river in (RIVER_ROOM, RIVER_DRAWN):
            self.assertGreater(wet_cues(code, river, 1.0, 0.0)[0], 0.9)
        for drawn_marsh in (0.0, 1.0):
            open_water, marsh = wet_cues(code, MARSH_ROOM, 1.0, drawn_marsh)
            self.assertLess(open_water, 0.2)
            self.assertGreater(marsh, 0.8)

    def test_pale_dry_ground_in_a_drawn_marsh_takes_no_marsh_tint(self):
        with open(SHADER, encoding="utf-8") as handle:
            code = handle.read()
        self.assertLess(wet_cues(code, PALE_DRY, 0.0, 1.0)[1], 0.1)

    def test_linear_limits_would_miss_baked_wood(self):
        linear = "float woods = smoothstep(0.0, 0.065, yellow) * (1.0 - smoothstep(0.01, 0.09, ruddy)) * (1.0 - smoothstep(0.045, 0.19, lightness));"
        self.assertLess(wood_cue(linear, BAKED_WOOD), 0.5)


if __name__ == "__main__":
    unittest.main()
