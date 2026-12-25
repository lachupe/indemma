# tier: fast
import glob
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import shader_inputs  # noqa: E402

FOLDERS = ("bake/land_painter", "src/shared/world/shaders", "src/runtime/world/shaders")
ROAD_STONES = "src/shared/world/shaders/road_stones.gdshaderinc"
GROUND_PICTURES = "src/shared/world/shaders/ground_pictures.gdshaderinc"
TOOL_ROWS = "tools/land_tiles_rows.py"


def shaders():
    out = {}
    for folder in FOLDERS:
        for path in glob.glob(os.path.join(ROOT, folder, "*.gdshader*")):
            if path.endswith(".uid"):
                continue
            with open(path, encoding="utf-8") as handle:
                out[os.path.relpath(path, ROOT)] = shader_inputs.strip_comments(handle.read())
    return out


class Faults(unittest.TestCase):
    def test_the_street_tone_power_is_one_constant_and_every_street_stone_reads_it(self):
        held = shaders()
        defined = [rel for rel, code in held.items() if re.search(r"const\s+float\s+STREET_TONE_POWER\s*=", code)]
        self.assertEqual(defined, [ROAD_STONES])
        old = [rel for rel, code in held.items() if re.search(r"\bsrgb_tone\b", code)]
        self.assertEqual(old, [])
        reads = sum(len(re.findall(r"\bstreet_tone\(", code)) for rel, code in held.items() if rel.startswith("bake/land_painter"))
        self.assertEqual(reads, 2)

    def test_the_drawn_mean_of_a_ground_is_one_function_both_painters_call(self):
        held = shaders()
        defined = [rel for rel, code in held.items() if re.search(r"vec3\s+cover_mean_drawn\s*\(\s*int\s+layer\s*\)\s*\{", code)]
        self.assertEqual(defined, [GROUND_PICTURES])
        old = [rel for rel, code in held.items() if re.search(r"srgb_in\(\s*cover_mean\(", code) and rel != GROUND_PICTURES]
        self.assertEqual(old, [])
        callers = sorted(rel for rel, code in held.items() if rel.startswith("bake/land_painter") and re.search(r"\bcover_mean_drawn\(layer\)", code))
        self.assertEqual(callers, ["bake/land_painter/cover_ground.gdshaderinc", "bake/land_painter/road_surface.gdshaderinc"])

    @unittest.skipUnless(os.path.exists(os.path.join(ROOT, TOOL_ROWS)), "the tool of package 2 is not on this branch")
    def test_the_tool_reads_both_from_the_shaders_and_holds_no_copy(self):
        with open(os.path.join(ROOT, TOOL_ROWS), encoding="utf-8") as handle:
            code = handle.read()
        self.assertEqual(re.findall(r"^STREET_TONE_POWER\s*=|^def cover_mean_drawn\b", code, re.M), [])
        self.assertIn("STREET_TONE_POWER", code)
        self.assertIn("cover_mean_drawn", code)


if __name__ == "__main__":
    unittest.main()
