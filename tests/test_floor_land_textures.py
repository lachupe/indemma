# tier: fast
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.surface import land_table
from tools.release import packs


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), encoding="utf-8") as handle:
        return handle.read()


class FloorLandTexturesTest(unittest.TestCase):
    def test_ground_textures_exist_and_ship_in_ground_pack(self):
        rules = packs.load(ROOT)
        self.assertTrue(land_table.GROUND_MAPS)
        for rel_path in land_table.GROUND_MAPS.values():
            self.assertTrue(os.path.isfile(os.path.join(ROOT, rel_path)), f"missing {rel_path}")
            self.assertTrue(os.path.isfile(os.path.join(ROOT, rel_path + ".import")), f"missing {rel_path}.import")
            self.assertEqual(rules.which(rel_path), "ground")
            self.assertEqual(rules.which(rel_path + ".import"), "ground")

    def test_rock_floor_uses_procedural_and_scanned_detail(self):
        shader = read_text("src/runtime/world/shaders/terrain_body.gdshaderinc")
        attach = read_text("src/runtime/rooms/room_attach.gd")
        self.assertIn('"rock_sample": floor_sample(CoverCodecs.LAYER_CAVE_ROCK)', attach)
        self.assertIn("uniform vec4 rock_sample;", shader)
        match = re.search(r"else if \(floor_kind == 7\)\s*\{([^}]+)\}", shader)
        self.assertIsNotNone(match)
        self.assertIn("rock_floor(", match.group(1))
        self.assertIn("floor_picture(p, grain_dx, grain_dy, rock_sample,", shader)

    def test_sampled_land_applies_near_detail_when_bake_absent(self):
        shader = read_text("src/runtime/world/shaders/world_terrain_sampled_body.gdshaderinc")
        texel_fn = re.search(r"float bake_texel_at\([^{]+\{([^}]+(?:\{[^}]*\}[^}]*)*)\}", shader)
        self.assertIsNotNone(texel_fn)
        self.assertIn("bake_rect[2].w > 0.0", texel_fn.group(1))
        fallback = re.search(r"if \(!has_near\)\s*\{([^}]+)\}", shader)
        self.assertIsNotNone(fallback)
        self.assertIn("gs_near_detail(", fallback.group(1))
        self.assertNotIn("return vec3(1.0)", fallback.group(1))


if __name__ == "__main__":
    unittest.main()
