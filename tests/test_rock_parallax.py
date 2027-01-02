"""The rock's parallax march, its bent normal and its near-camera read (FIX.1923), run from the shader's own lines on made-up input."""

from __future__ import annotations

import math
import re
import unittest
from collections.abc import Callable
from pathlib import Path
from random import Random
from types import SimpleNamespace

ROOT = Path(__file__).resolve().parent.parent
INCLUDE = ROOT / "src/shared/world/shaders/rock_parallax.gdshaderinc"
CAVE = ROOT / "src/runtime/world/shaders/cave_shell_top.gdshader"
USERS = ("src/runtime/world/shaders/cave_shell_top.gdshader", "src/runtime/world/shaders/rock_mass.gdshader")


class Vec(tuple[float, float, float]):
    def __add__(self, other: object) -> Vec:
        assert isinstance(other, Vec)
        return Vec(a + b for a, b in zip(self, other, strict=True))

    def __sub__(self, other: Vec) -> Vec:
        return Vec(a - b for a, b in zip(self, other, strict=True))

    def __mul__(self, other: object) -> Vec:
        if isinstance(other, Vec):
            return Vec(a * b for a, b in zip(self, other, strict=True))
        assert isinstance(other, (int, float))
        return Vec(a * other for a in self)

    __rmul__ = __mul__

    def __truediv__(self, other: object) -> Vec:
        if isinstance(other, Vec):
            return Vec(a / b for a, b in zip(self, other, strict=True))
        assert isinstance(other, (int, float))
        return self * (1.0 / other)

    @property
    def x(self) -> float:
        return self[0]

    @property
    def y(self) -> float:
        return self[1]

    @property
    def z(self) -> float:
        return self[2]


def vec3(*values: float) -> Vec:
    return Vec(values * 3 if len(values) == 1 else values)


def length(a: Vec) -> float:
    return math.sqrt(dot(a, a))


def absolute(a: Vec) -> Vec:
    return Vec(abs(x) for x in a)


def power(a: Vec, b: Vec) -> Vec:
    return Vec(x**y for x, y in zip(a, b, strict=True))


def largest(a: Vec | float, b: Vec | float) -> Vec | float:
    if isinstance(a, Vec) and isinstance(b, Vec):
        return Vec(max(x, y) for x, y in zip(a, b, strict=True))
    assert isinstance(a, (int, float))
    assert isinstance(b, (int, float))
    return max(a, b)


def smoothstep(low: Vec | float, high: Vec | float, at: Vec | float) -> Vec | float:
    if not isinstance(at, Vec):
        assert isinstance(low, (int, float))
        assert isinstance(high, (int, float))
        k = min(max((at - low) / (high - low), 0.0), 1.0)
        return k * k * (3.0 - 2.0 * k)
    assert isinstance(low, Vec)
    assert isinstance(high, Vec)
    ramp = [min(max((x - a) / (b - a), 0.0), 1.0) for a, b, x in zip(low, high, at, strict=True)]
    return Vec(k * k * (3.0 - 2.0 * k) for k in ramp)


def dot(a: Vec, b: Vec) -> float:
    return sum(x * y for x, y in zip(a, b, strict=True))


def normalize(a: Vec) -> Vec:
    return a * (1.0 / math.sqrt(dot(a, a)))


def mix(a: float, b: float, k: float) -> float:
    return a + (b - a) * k


def body(name: str, path: Path = INCLUDE) -> str:
    text = path.read_text()
    found = re.search(rf"^\w+ {name}\(([^)]*)\) \{{\n(.*?)^\}}$", text, re.M | re.S)
    assert found, name
    return found.group(0)


def shader_function(name: str, path: Path = INCLUDE) -> Callable[..., object]:
    lines = body(name, path).splitlines()
    arguments = [a.split()[-1] for a in lines[0].split("(", 1)[1].rsplit(")", 1)[0].split(",")]
    out = [f"def {name}({', '.join(arguments)}):"]
    depth = 1
    for line in lines[1:-1]:
        code = line.strip()
        if code == "}":
            depth -= 1
            continue
        code = code.rstrip(";").replace("||", "or").replace("&&", "and")
        code = re.sub(r"^(float|vec3) ", "", code)
        opens = re.fullmatch(r"if \((.*)\) \{", code)
        out.append("    " * depth + (f"if {opens.group(1)}:" if opens else code))
        depth += 1 if opens else 0
    scope: dict[str, object] = {"dot": dot, "normalize": normalize, "mix": mix, "max": largest, "vec3": vec3, "length": length, "abs": absolute, "pow": power, "smoothstep": smoothstep, "sqrt": math.sqrt}
    scope.update({k: float(v) for k, v in re.findall(r"^const float (\w+) = ([\d.]+);$", path.read_text(), re.M)})
    exec("\n".join(out), scope)
    function = scope[name]
    assert callable(function)
    return function


def direction(random: Random) -> Vec:
    while True:
        v = Vec(random.uniform(-1.0, 1.0) for _ in range(3))
        if 0.01 < dot(v, v) <= 1.0:
            return normalize(v)


class RockParallax(unittest.TestCase):
    def test_the_hit_on_a_straight_slope_is_exact(self) -> None:
        hit = shader_function("rock_parallax_hit")
        for start, slope in ((0.3, 0.0), (0.0, 0.7), (0.8, -0.5), (0.55, 0.2)):

            def gap(t: float, start: float = start, slope: float = slope) -> float:
                return t - (1.0 - (start + slope * t))

            t = 0.0
            while gap(t + 1.0 / 14.0) < 0.0:
                t += 1.0 / 14.0
            found = hit(t, t + 1.0 / 14.0, gap(t), gap(t + 1.0 / 14.0))
            assert isinstance(found, float)
            self.assertAlmostEqual(gap(found), 0.0, places=9)

    def test_every_march_takes_its_hit_and_its_true_start_from_the_height(self) -> None:
        for name in ("rock_parallax", "rock_parallax_layer", "rock_relief_uv"):
            text = body(name)
            self.assertIn("rock_parallax_hit(last_t, t, last_gap, gap)", text)
            self.assertNotIn("float last_gap = 0.0", text)
            self.assertRegex(text, r"float last_gap = \w+_height\(.*\) - 1\.0;")

    def test_a_bent_normal_never_turns_from_a_light_the_surface_faces(self) -> None:
        seen = shader_function("rock_normal_seen")
        random = Random(1923)
        turned = 0
        for _ in range(20000):
            surface, bent, to_eye = direction(random), direction(random), direction(random)
            if dot(surface, to_eye) < 0.02:
                continue
            out = seen(bent, surface, to_eye)
            assert isinstance(out, Vec)
            self.assertAlmostEqual(dot(out, out), 1.0, places=6)
            self.assertGreaterEqual(dot(out, to_eye), 0.5 * dot(surface, to_eye) - 1e-6)
            turned += out != bent
        self.assertGreater(turned, 1000)

    def test_a_bent_normal_that_mirrors_above_the_surface_is_kept(self) -> None:
        seen = shader_function("rock_normal_seen")
        surface = Vec((0.0, 1.0, 0.0))
        to_eye = normalize(Vec((0.6, 0.8, 0.0)))
        bent = normalize(Vec((0.2, 1.0, 0.1)))
        self.assertEqual(seen(bent, surface, to_eye), bent)

    def test_an_upright_face_with_an_upward_normal_does_not_read_the_top_projection(self) -> None:
        weights = shader_function("rock_projection_weights")
        out = weights(normalize(Vec((0.0, 0.8, 0.6))), Vec((0.0, 0.0, -0.003)))
        assert isinstance(out, Vec)
        self.assertEqual(out.y, 0.0)
        self.assertAlmostEqual(out.z, 1.0, places=6)

    def test_a_gently_curved_face_keeps_its_weights(self) -> None:
        weights = shader_function("rock_projection_weights")
        random = Random(1923)
        kept = 0
        for _ in range(20000):
            n = direction(random)
            face = normalize(n + direction(random) * 0.1)
            if any(abs(a) > 0.2 and abs(b) < 0.5 for a, b in zip(n, face, strict=True)):
                continue
            out = weights(n, face * 0.003)
            assert isinstance(out, Vec)
            plain = power(absolute(n), vec3(4.0))
            for got, want in zip(out, plain / sum(plain), strict=True):
                self.assertAlmostEqual(got, want, delta=0.01)
            kept += 1
        self.assertGreater(kept, 1000)

    def test_the_rock_shaders_share_the_rule_and_read_with_the_unshifted_gradients(self) -> None:
        for path in USERS:
            text = (ROOT / path).read_text()
            self.assertIn("rock_normal_seen(", text, path)
            self.assertIn("vec3 w = rock_projection_weights(rock_normal, ", text, path)
            self.assertRegex(text, r"rock_parallax(_layer)?\(world, rock_normal, w, ", path)
            self.assertIn("rock_parallax_unfolded(rock_normal, VERTEX, ", text, path)
            self.assertNotRegex(text, r"dFd[xy]\(rock_world\)", path)
            self.assertNotRegex(text, r"texture\(rock_(map|normals), u[xyz]\)", path)


PIXEL = 2.0 * math.tan(math.radians(72.0) / 2.0) / 800.0
TEXEL = 13.0 / 1024.0


def wall_gradients(random: Random, distance: float) -> tuple[Vec, Vec]:
    across = direction(random)
    other = direction(random)
    down = normalize(other - across * dot(across, other))
    return across * (PIXEL * distance), down * (PIXEL * distance * random.uniform(1.0, 6.0))


class StoneTurn(unittest.TestCase):
    def test_a_turned_stone_is_read_where_it_lay_shut(self) -> None:
        shut, opened = (shader_function(name, CAVE) for name in ("turned_shut", "turned_open"))
        for degrees in (0.0, 45.0, 90.0):
            turn = math.radians(degrees)
            stone = SimpleNamespace(x=0.0, y=0.0, z=math.cos(turn), w=math.sin(turn))
            for function in (shut, opened):
                function.__globals__["stone_turn"] = stone
            random = Random(932)
            for _ in range(200):
                way = direction(random)
                laid = Vec((way.x * math.cos(turn) - way.z * math.sin(turn), way.y, way.z * math.cos(turn) + way.x * math.sin(turn)))
                back, again = shut(laid), opened(way)
                assert isinstance(back, Vec)
                assert isinstance(again, Vec)
                for got, want in zip((*back, *again), (*way, *laid), strict=True):
                    self.assertAlmostEqual(got, want, places=9)
                if degrees == 0.0:
                    self.assertEqual(back, way)


class RockNear(unittest.TestCase):
    def test_a_second_finer_read_comes_in_only_where_the_stone_picture_is_enlarged(self) -> None:
        fine = shader_function("stone_fine", CAVE)
        random = Random(1923)
        for _ in range(4000):
            distance = math.exp(random.uniform(math.log(0.5), math.log(40.0)))
            weight = fine(*wall_gradients(random, distance))
            assert isinstance(weight, float)
            pixels = TEXEL / (PIXEL * distance)
            if pixels <= 0.999:
                self.assertAlmostEqual(weight, 0.0, places=6)
            if pixels > 1.02:
                self.assertGreater(weight, 0.0)
            if pixels >= 2.0:
                self.assertAlmostEqual(weight, 1.0, places=6)
        last = 1.0
        for step in range(1, 800):
            weight = fine(Vec((PIXEL * step * 0.02, 0.0, 0.0)), Vec((0.0, PIXEL * step * 0.02, 0.0)))
            assert isinstance(weight, float)
            self.assertLessEqual(weight, last + 1e-9)
            self.assertLess(last - weight, 0.05)
            last = weight
        ratio = re.search(r"^const float ROCK_FINE = ([\d.]+);$", CAVE.read_text(), re.M)
        assert ratio
        self.assertLessEqual(TEXEL / float(ratio.group(1)) / (PIXEL * 2.0), 1.5)

    def test_the_finer_read_breaks_up_the_coarse_one_and_keeps_its_brightness(self) -> None:
        shade = shader_function("stone_shade", CAVE)
        mean = Vec((0.3, 0.25, 0.2))
        light, dark = mean * 1.4, mean * 0.6
        self.assertEqual(shade(light, dark, mean, 0.0), light)
        half = shade(light, mean, mean, 1.0)
        assert isinstance(half, Vec)
        for got, want in zip(half, mean * 1.2, strict=True):
            self.assertAlmostEqual(got, want)
        for weight in (0.3, 1.0):
            total = vec3(0.0)
            for coarse in (light, dark):
                for near in (light, dark):
                    out = shade(coarse, near, mean, weight)
                    assert isinstance(out, Vec)
                    total = total + out * 0.25
            for got, want in zip(total, mean, strict=True):
                self.assertAlmostEqual(got, want)

    def test_colour_and_bump_are_both_read_again_finer(self) -> None:
        for name, coarse in (("stone_read", "stone_colour"), ("stone_tilt", "stone_slope")):
            text = body(name, CAVE)
            self.assertIn("stone_fine(qx, qy)", text, name)
            self.assertIn(f"{coarse}(q * ROCK_FINE, qx * ROCK_FINE, qy * ROCK_FINE, w, layer)", text, name)


if __name__ == "__main__":
    unittest.main()
