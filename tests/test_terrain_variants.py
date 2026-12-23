# tier: fast
# guards: src/runtime/world/shaders/terrain_body.gdshaderinc src/runtime/world/shaders/terrain_water.gdshader src/runtime/world/shaders/terrain_bottom.gdshader tools/shader_inputs.py
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import shader_inputs as si  # noqa: E402

TERRAIN_WATER = 'src/runtime/world/shaders/terrain_water.gdshader'
TERRAIN_BOTTOM = 'src/runtime/world/shaders/terrain_bottom.gdshader'
WATER_ONLY = ('bed_floor', 'sea_share', 'course_turn', 'stream_margin')


def functions(shader, family):
    return si.functions_of(si.preprocess(os.path.join(ROOT, shader), {}, family))


def words_of(found, names):
    words = set()
    for name in names:
        words.update(re.findall(r'[A-Za-z_]\w*', found[name]))
    return words


class TheOldLandFloor(unittest.TestCase):
    def test_nothing_names_the_shader_the_floor_shaders_replaced(self):
        found = []
        for top in ('src', 'data/render'):
            for dirpath, _, names in os.walk(os.path.join(ROOT, top)):
                for name in names:
                    path = os.path.join(dirpath, name)
                    with open(path, encoding='utf-8', errors='ignore') as handle:
                        if 'terrain_land' in handle.read():
                            found.append(os.path.relpath(path, ROOT))
        self.assertEqual(found, [])


class TheWaterFloor(unittest.TestCase):
    def test_terrain_water_draws_its_bed_and_no_ground(self):
        for family in si.FAMILIES:
            found = functions(TERRAIN_WATER, family)
            reach = si.reachable(found, ('fragment',))
            self.assertIn('bed_floor', reach, family)
            self.assertFalse('built_floor' in si.reachable(found, ('bed_floor',)), family)


class TheSeaBottom(unittest.TestCase):
    def test_terrain_bottom_draws_its_bed_and_no_water_or_ground(self):
        for family in si.FAMILIES:
            found = functions(TERRAIN_BOTTOM, family)
            reach = si.reachable(found, ('fragment',))
            self.assertIn('built_floor', reach, family)
            self.assertEqual(sorted(reach & set(WATER_ONLY + ('land', 'marsh_land'))), [], family)


if __name__ == '__main__':
    unittest.main()
