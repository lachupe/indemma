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


class Reads(unittest.TestCase):
    def test_no_texture_call_stands_in_the_near_land(self):
        self.assertEqual(re.findall(r"(?<![A-Za-z_])texture\(", text_of(NEAR[0])), [])


class Sun(unittest.TestCase):
    def test_the_sun_takes_the_land_by_the_normal_that_leans_no_further_than_a_rooms_ground(self):
        code = text_of(NEAR[1])
        self.assertIn("lit_normal = slope_sun_normal(shaded_normal)", code)
        self.assertEqual(re.findall(r"look\.normal\s*=\s*([^;]+);", code), ["lit_normal"])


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
        self.assertEqual(mesa, size.GATE_MESA, "the pinned compiler in %s did not answer; remove the folder to fetch it again" % size.pinned_folder())
        self.assertLessEqual(found["land, Mobile"], size.GATE)

    def test_the_land_reads_no_more_textures_at_most_than_the_gate(self):
        for name, (total, by_call) in size.read_counts().items():
            self.assertLessEqual(total, size.READS_GATE, "%s: %s" % (name, by_call))


class CutLayout(unittest.TestCase):
    def test_the_shader_reads_the_cut_grid_as_the_game_writes_it(self):
        with open(os.path.join(ROOT, "src/runtime/world/land_cut_grid.gd"), encoding="utf-8") as handle:
            wrote = {name: float(value) for name, value in re.findall(r"^const (\w+): \w+ = ([\d.]+)$", handle.read(), re.M)}
        with open(os.path.join(ROOT, "src/runtime/world/shaders/land_shell.gdshaderinc"), encoding="utf-8") as handle:
            shader = handle.read()
        body = shader[shader.index("bool in_land_cut(") :]
        body = body[: body.index("\n}\n")]
        found = {
            "ROW": int(re.search(r"const uint CUT_ROW = (\d+)u;", shader).group(1)),
            "records a row": int(re.search(r"const uint CUT_RECORDS_A_ROW = (\d+)u;", shader).group(1)),
            "BUCKET": float(re.search(r"uniform vec4 land_cut_box = vec4\(0\.0, 0\.0, ([\d.]+), 0\.0\);", shader).group(1)),
            "TEXEL": 1 << int(re.search(r"span >> (\d+)u", body).group(1)),
            "texel mask": int(re.search(r"span & (\d+)u", body).group(1)),
            "ENTRY_TEXELS": int(re.search(r"% CUT_RECORDS_A_ROW\) \* (\d+),", body).group(1)),
            "HELD_BITS": int(re.search(r"told >> (\d+);", body).group(1)),
            "HELD_MOST": int(re.search(r"told & (\d+);", body).group(1)),
        }
        self.assertEqual(found, {
            "ROW": wrote["ROW"],
            "records a row": wrote["ROW"] // wrote["ENTRY_TEXELS"],
            "BUCKET": wrote["BUCKET"],
            "TEXEL": wrote["TEXEL"],
            "texel mask": wrote["TEXEL"] - 1,
            "ENTRY_TEXELS": wrote["ENTRY_TEXELS"],
            "HELD_BITS": wrote["HELD_BITS"],
            "HELD_MOST": wrote["HELD_MOST"],
        })
        self.assertEqual(wrote["HELD_MOST"], (1 << int(wrote["HELD_BITS"])) - 1)
        self.assertEqual(size.LOOP_MOST["in_land_cut"]["held"], wrote["HELD_MOST"])


class ReadCount(unittest.TestCase):
    def count(self, body, more=""):
        return size.reads("const int MOST = 3;\n%s\nvoid fragment() {\n%s\n}\n" % (more, body))[0]

    def test_a_loop_multiplies_what_it_holds_and_a_call_is_followed(self):
        helper = "float two(vec2 p) {\n\treturn texture(a, p).r + textureLod(a, p, 0.0).r;\n}"
        self.assertEqual(self.count("for (int k = 0; k < MOST + int(min(cover_strength, 0.0)); k++) {\n\tx += two(p);\n}\nx += texelFetch(a, ivec2(0), 0).r;", helper), 7)

    def test_both_sides_of_a_branch_count(self):
        self.assertEqual(self.count("if (x > 0.0) {\n\ty = texture(a, p).r;\n} else {\n\ty = textureGrad(a, p, d, d).r;\n}"), 2)

    def test_an_inclusive_bound_and_nested_loops(self):
        self.assertEqual(self.count("for (int j = -1; j <= 1; j++) {\n\tfor (int i = -1; i <= 1; i++) {\n\t\ty += texture(a, p).r;\n\t}\n}"), 9)

    def test_a_loop_without_a_known_end_is_refused(self):
        with self.assertRaises(ValueError):
            self.count("for (int k = 0; k < some_count; k++) {\n\ty += texture(a, p).r;\n}")

    def test_what_cannot_be_counted_is_refused(self):
        for body in ("while (x < 1.0) {\n\ty += texture(a, p).r;\n}", "for (int k = 0; k < 3; k++)\n\ty += texture(a, p).r;", "do {\n\ty += texture(a, p).r;\n} while (x < 1.0);"):
            with self.assertRaises(ValueError, msg=body):
                self.count(body)

    def test_every_kind_of_read_counts(self):
        self.assertEqual(self.count("y = textureLodOffset(a, p, 0.0, ivec2(1)).r + textureProj(a, q).r + texelFetchOffset(a, t, 0, ivec2(1)).r;"), 3)

    def test_a_function_that_returns_an_array_is_followed(self):
        self.assertEqual(self.count("float[2] h = both(p);", "float[2] both(vec2 p) {\n\treturn float[2](texture(a, p).r, texture(a, p).g);\n}"), 2)

    def test_a_declared_loop_end_belongs_to_its_function(self):
        with self.assertRaises(ValueError):
            self.count("for (int k = first; k < first + held; k++) {\n\ty += texture(a, p).r;\n}")

    def test_the_gate_says_when_it_cannot_judge(self):
        if not size.available():
            self.skipTest("no compiler or graphics libraries for the stub device")
        kept = size.pinned
        told = sys.argv

        def fails():
            raise RuntimeError("no compiler")
        size.pinned = fails
        sys.argv = ["land_shader_size.py", "--gate"]
        try:
            self.assertEqual(size.main(), 3)
        finally:
            size.pinned = kept
            sys.argv = told

    def test_textureSize_is_no_read(self):
        self.assertEqual(self.count("ivec2 s = textureSize(a, 0);"), 0)


if __name__ == "__main__":
    unittest.main()
