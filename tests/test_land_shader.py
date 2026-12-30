# tier: fast
"""The land's shader (PERF.216 package 5, contract 7 and 10): its texture inputs, the rules of its text, and its size.

    python3 -m unittest tests.test_land_shader
"""
# guards: src/runtime/world/shaders/land*.gdshader* tools/land_shader_size.py tools/shader_size
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import land_shader_size as size  # noqa: E402
import shader_inputs as si  # noqa: E402

FOLDER = "src/runtime/world/shaders/"
ENTRIES = (FOLDER + "land.gdshader", FOLDER + "land_lit.gdshader")
NEAR = (FOLDER + "land_near.gdshaderinc", FOLDER + "land_light.gdshaderinc", FOLDER + "land_shell.gdshaderinc")
OWN_COUNT = ("in_land_cut", "room_covers")
ELEVATIONS = (-9.2, -4.6, 0.0, 4.6, 9.2)
FOR = re.compile(r"for \(int (\w+) = ([^;]*); \1 (<=|>=|<|>) ([^;]*); \1(\+\+|--)\)")


def text_of(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return si.strip_comments(handle.read())


def reached(path, seen=None):
    seen = set() if seen is None else seen
    if path in seen:
        return seen
    seen.add(path)
    for name in re.findall(r'#include\s+"res://([^"]+)"', text_of(path)):
        reached(name, seen)
    return seen


class Inputs(unittest.TestCase):
    def test_the_land_declares_14_on_forward_plus_and_mobile_and_13_on_compatibility(self):
        for shader in ENTRIES:
            got = {}
            for family in si.FAMILIES:
                declared, used = si.analyse(si.preprocess(os.path.join(ROOT, shader), {}, family))
                got[family] = (declared, used)
            self.assertEqual(got, {"rd": (14, 14), "mobile": (14, 14), "compatibility": (13, 13)}, shader)


def near_loops(shader, family):
    defines = {}
    code = si.preprocess(os.path.join(ROOT, shader), defines, family)
    held = {name: int(value) for name, value in re.findall(r"const int (\w+) = (\d+);", code)}
    uniforms = set(re.findall(r"uniform\s+(?:(?:highp|mediump|lowp)\s+)?\w+\s+(\w+)", code))
    functions = si.functions_of(code)
    near = set().union(*(si.defined_in(os.path.join(ROOT, path)) for path in NEAR))
    loops = []
    for function in sorted(near & set(functions)):
        if function in OWN_COUNT:
            continue
        body = re.sub(r"[A-Za-z_]\w*", lambda m: defines.get(m[0]) or m[0], functions[function])
        found = FOR.findall(body)
        if len(found) != len(re.findall(r"\b(?:for|while)\b", body)):
            raise ValueError("a loop of %s has a form this test cannot count" % function)
        loops += [(function, loop) for loop in found]
    return loops, uniforms, held


def turns(loop, values):
    _name, start, compare, end, step = loop
    first, last = (eval(text, {"__builtins__": {}, "int": int, "min": min, "max": max}, values) for text in (start, end))
    span = last - first if step == "++" else first - last
    return max(0, span + (1 if compare in ("<=", ">=") else 0))


class Cuts(unittest.TestCase):
    def test_the_shader_reads_the_cut_grid_as_it_is_packed(self):
        grid = text_of("src/runtime/world/land_cut_grid.gd")
        shell = text_of(FOLDER + "land_shell.gdshaderinc")
        packed = {name: int(re.search(r"const %s: int = (\d+)" % name, grid)[1]) for name in ("ENTRY", "ROW", "RECORDS_A_ROW")}
        self.assertEqual(int(re.search(r"CUT_RECORDS_A_ROW = (\d+)u", shell)[1]), packed["RECORDS_A_ROW"])
        self.assertEqual(int(re.search(r"CUT_ROW = (\d+)u", shell)[1]), packed["ROW"])
        self.assertEqual(int(re.search(r"CUT_RECORDS_A_ROW\) \* (\d+),", shell)[1]), packed["ENTRY"])
        self.assertLessEqual(packed["ENTRY"] * packed["RECORDS_A_ROW"], packed["ROW"])

    def test_a_cut_is_passed_over_at_and_above_its_ceiling(self):
        shell = text_of(FOLDER + "land_shell.gdshaderinc")
        self.assertIn("height >= texelFetch(land_window, e + ivec2(5, 0), 0).r", shell)
        self.assertIn("in_land_cut(world_xz, world_at.y)", shell)


class Reads(unittest.TestCase):
    def test_no_texture_call_stands_in_the_near_land(self):
        self.assertEqual(re.findall(r"(?<![A-Za-z_])texture\(", text_of(NEAR[0])), [])


class Loops(unittest.TestCase):
    def test_every_near_loop_turns_as_often_at_any_elevation_and_reads_a_uniform_the_compiler_cannot_unroll(self):
        for shader in ENTRIES:
            for family in si.FAMILIES:
                loops, uniforms, held = near_loops(shader, family)
                self.assertTrue(loops)
                for function, loop in loops:
                    with self.subTest(shader=shader, family=family, function=function, loop=loop):
                        self.assertTrue(uniforms & set(re.findall(r"[A-Za-z_]\w*", loop[1] + " " + loop[3])))
                        counts = {turns(loop, dict(held, cover_level=level, cover_strength=known)) for level in ELEVATIONS for known in (0.0, 1.0)}
                        self.assertEqual(len(counts), 1, counts)
                        self.assertGreater(min(counts), 1)


class Forbid(unittest.TestCase):
    def test_nothing_of_the_land_shader_includes_the_painter(self):
        for entry in ENTRIES:
            for path in sorted(reached(entry)):
                self.assertFalse(path.startswith("bake/"), "%s reaches %s" % (entry, path))
                self.assertNotIn("land_near_codec", path)

    def test_the_land_declares_no_input_of_the_painter(self):
        painter = ("world_classes", "world_sea_mask", "world_land", "world_paint", "sight_mask", "ground_field", "bake_near_levels", "cover_all_tables", "cover_held_tables", "place_more")
        for entry in ENTRIES:
            code = si.preprocess(os.path.join(ROOT, entry), {}, "rd")
            for name in painter:
                self.assertIsNone(re.search(r"uniform[^;]*\b%s\b" % name, code), "%s declares %s" % (entry, name))


class Size(unittest.TestCase):
    def test_the_land_is_under_the_gate_with_the_compiler_the_gate_was_set_with(self):
        if not size.available():
            self.skipTest("no compiler or graphics libraries for the stub device")
        found, mesa = size.sizes()
        print("land shader size, Mesa %s: %s" % (mesa, {k: v for k, v in found.items() if "sends" not in k}))
        if mesa != size.GATE_MESA:
            self.skipTest("the gate of %d counts with Mesa %s, this is Mesa %s" % (size.GATE, size.GATE_MESA, mesa))
        self.assertLessEqual(found["land, Mobile"], size.GATE)


if __name__ == "__main__":
    unittest.main()
