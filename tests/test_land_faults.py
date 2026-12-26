# tier: fast
import glob
import os
import re
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import land_tiles_rows  # noqa: E402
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
    for required in (ROAD_STONES, GROUND_PICTURES):
        if not out.get(required, "").strip():
            raise AssertionError(f"cannot check missing or empty shader {required}")
    return out


class Faults(unittest.TestCase):
    def test_no_street_stone_is_toned_a_second_time(self):
        held = shaders()
        old = [rel for rel, code in held.items() if re.search(r"\b(?:srgb_tone|street_tone|STREET_TONE_POWER)\b", code)]
        self.assertEqual(old, [])

    def test_ground_painters_do_not_apply_a_second_transfer(self):
        held = shaders()
        duplicate = [rel for rel, code in held.items() if rel != GROUND_PICTURES and re.search(r"\bvec3\s+cover_mean_drawn\s*\([^)]*\)\s*\{", code)]
        self.assertEqual(duplicate, [])
        old = [rel for rel, code in held.items() if re.search(r"srgb_in\(\s*cover_mean\(", code) and rel != GROUND_PICTURES]
        self.assertEqual(old, [])

    def test_street_stones_use_the_shader_palette(self):
        old = land_tiles_rows.shader_constant

        def changed(path, key):
            return [0.11, 0.22, 0.33] if key == "STREET_DWARVEN_SRGB" else old(path, key)

        with mock.patch.object(land_tiles_rows, "shader_constant", changed):
            stones = land_tiles_rows.street_stone()
        self.assertEqual(stones["dwarven_tiles"].tolist(), [0.11, 0.22, 0.33])
        self.assertEqual(stones["setts"].tolist(), old(ROAD_STONES, "STREET_SETTS_SRGB"))

    def test_the_tool_holds_no_copy(self):
        with open(os.path.join(ROOT, TOOL_ROWS), encoding="utf-8") as handle:
            code = handle.read()
        self.assertEqual(re.findall(r"^STREET_DWARVEN_SRGB\s*=|^DWARVEN_TILES_SRGB\s*=|^def cover_mean_drawn\b", code, re.M), [])


if __name__ == "__main__":
    unittest.main()
