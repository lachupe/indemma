# tier: fast
# guards: src/runtime/world/shaders/terrain_body.gdshaderinc src/runtime/world/shaders/terrain_water.gdshader src/runtime/world/shaders/terrain_bottom.gdshader src/runtime/world/shaders/terrain_land.gdshader tools/shader_inputs.py
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import shader_inputs as si  # noqa: E402

TERRAIN_WATER = 'src/runtime/world/shaders/terrain_water.gdshader'
TERRAIN_BOTTOM = 'src/runtime/world/shaders/terrain_bottom.gdshader'
TERRAIN_LAND = 'src/runtime/world/shaders/terrain_land.gdshader'
LAND_ONLY = ('dwarven_tiles', 'frontage_wear')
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


class TheWaterFloor(unittest.TestCase):
    def test_terrain_water_draws_its_bed_and_no_ground(self):
        for family in si.FAMILIES:
            found = functions(TERRAIN_WATER, family)
            reach = si.reachable(found, ('fragment',))
            self.assertIn('bed_floor', reach, family)
            self.assertEqual(sorted(reach & set(LAND_ONLY)), [], family)
            self.assertFalse('built_floor' in si.reachable(found, ('bed_floor',)), family)


class TheSeaBottom(unittest.TestCase):
    def test_terrain_bottom_draws_its_bed_and_no_water_or_ground(self):
        for family in si.FAMILIES:
            found = functions(TERRAIN_BOTTOM, family)
            reach = si.reachable(found, ('fragment',))
            self.assertIn('built_floor', reach, family)
            self.assertEqual(sorted(reach & set(LAND_ONLY + WATER_ONLY + ('land', 'marsh_land'))), [], family)


if __name__ == '__main__':
    unittest.main()
