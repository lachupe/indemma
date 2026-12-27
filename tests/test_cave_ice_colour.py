# tier: fast
# guards: src/*.gdshader bake/cave_shell/tone.py
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import tone  # noqa: E402

SHADER = os.path.join(ROOT, "src/runtime/world/shaders/cave_shell_top.gdshader")
ICE = tone.LAYERS.index("ice")
ROCK = tone.LAYERS.index("granite")
BROWN = (0.42, 0.33, 0.24)


def mix(a, b, t):
    if isinstance(a, tuple):
        return tuple(mix(x, y, t) for x, y in zip(a, b, strict=True))
    return a + (b - a) * t


def colour_of(first, second, k):
    with open(SHADER, encoding="utf-8") as shader:
        code = shader.read()
    values = {"mix": mix, "float": float, "int": int, "k": k, "albedo": BROWN,
              "two": type("Two", (), {"x": float(first), "y": float(second)})}
    values["ICE_LAYER"] = int(re.search(r"const int ICE_LAYER = (\d+);", code).group(1))
    values["ICE_BODY"] = tuple(float(x) for x in re.search(r"const vec3 ICE_BODY = vec3\(([^)]*)\);", code).group(1).split(","))
    body = code[code.index("void fragment()"):]
    for name, expression in re.findall(r"^\t+(?:float )?(icy|albedo) = (mix\(albedo, ICE_BODY, icy\)|[^;]*ICE_LAYER[^;]*);$", body, re.M):
        values[name] = eval(expression, {"__builtins__": {}}, values)
    return values["albedo"]


def ice_body():
    return colour_of(ICE, ICE, 0.5)


class CaveIceColour(unittest.TestCase):
    def assert_colour(self, got, want):
        for a, b in zip(got, want, strict=True):
            self.assertAlmostEqual(a, b, places=2)

    def test_ice_over_a_brown_frame_is_a_muted_cool_colour(self):
        red, green, blue = ice_body()
        self.assertLess(red, green)
        self.assertLess(green, blue)
        self.assertLess(blue, 0.9)

    def test_other_rock_keeps_the_frame_s_colour(self):
        self.assert_colour(colour_of(ROCK, ROCK, 0.5), BROWN)

    def test_where_rock_meets_ice_the_two_colours_blend(self):
        self.assert_colour(colour_of(ROCK, ICE, 0.5), mix(BROWN, ice_body(), 0.5))


if __name__ == "__main__":
    unittest.main()
