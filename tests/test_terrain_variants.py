# tier: fast
# guards: src/runtime/world/shaders/terrain_body.gdshaderinc src/runtime/world/shaders/terrain.gdshader src/runtime/world/shaders/terrain_land.gdshader tools/shader_inputs.py
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import shader_inputs as si  # noqa: E402

TERRAIN = 'src/runtime/world/shaders/terrain.gdshader'
TERRAIN_LAND = 'src/runtime/world/shaders/terrain_land.gdshader'
WATER_ONLY = ('bed_floor', 'sea_share', 'course_turn', 'stream_margin')


def functions(shader, family):
    return si.functions_of(si.preprocess(os.path.join(ROOT, shader), {}, family))


def words_of(found, names):
    words = set()
    for name in names:
        words.update(re.findall(r'[A-Za-z_]\w*', found[name]))
    return words


class TheLandFloor(unittest.TestCase):
    def test_terrain_land_reaches_no_water_room_floor_on_any_renderer(self):
        for family in si.FAMILIES:
            found = functions(TERRAIN_LAND, family)
            reach = si.reachable(found, ('fragment',))
            self.assertIn('fragment', reach, family)
            self.assertEqual(sorted(reach & set(WATER_ONLY)), [], family)

    def test_terrain_land_holds_no_sea_bottom(self):
        for family in si.FAMILIES:
            found = functions(TERRAIN_LAND, family)
            self.assertFalse('caustics' in words_of(found, si.reachable(found, ('fragment',))), family)


class TheWaterBed(unittest.TestCase):
    def test_terrain_draws_its_bed_without_the_paving(self):
        for family in si.FAMILIES:
            found = functions(TERRAIN, family)
            self.assertTrue('bed_floor' in si.reachable(found, ('fragment',)), family)
            self.assertTrue('floor_look' in found, family)
            self.assertFalse('floor_look' in si.reachable(found, ('bed_floor',)), family)


if __name__ == '__main__':
    unittest.main()
