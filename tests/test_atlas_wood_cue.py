"""The atlas wood cue reads baked sRGB wood and leaves grass alone (FEAT.626).

    python3 -m unittest tests.test_atlas_wood_cue
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHADER = os.path.join(ROOT, "src/runtime/world/shaders/world_terrain_sampled_body.gdshaderinc")
LUMA = (0.2126, 0.7152, 0.0722)
WOODS_LINE = re.compile(r"float woods = ([^;]+);")
STEP = re.compile(r"smoothstep\(\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)\s*,\s*(\w+)\s*\)")
BAKED_WOOD = (64, 79, 64)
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


class AtlasWoodCue(unittest.TestCase):
    def test_baked_wood_is_wood_and_level_grass_is_not(self):
        with open(SHADER, encoding="utf-8") as handle:
            code = handle.read()
        self.assertGreater(wood_cue(code, BAKED_WOOD), 0.5)
        self.assertLess(wood_cue(code, LEVEL_GRASS), 0.1)

    def test_linear_limits_would_miss_baked_wood(self):
        linear = "float woods = smoothstep(0.0, 0.065, yellow) * (1.0 - smoothstep(0.01, 0.09, ruddy)) * (1.0 - smoothstep(0.045, 0.19, lightness));"
        self.assertLess(wood_cue(linear, BAKED_WOOD), 0.5)


if __name__ == "__main__":
    unittest.main()
