"""tools/readings_ground.py (TODO Y.12, first step: data only): the readings' particles and ground cover as the shipped
layer data/overlays/readings_ground.json. Pins the rows taken (quoted only, kind as a word or {kind, amount}) and the
shipped layer's shape: only `particles` and `ground_cover`, each with kind, origin and evidence, and the family each
kind is sorted into (ARCH.26, data/vocab/ground_families.json).
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_ground as rg  # noqa: E402
from bake.layout_py import overlay_load  # noqa: E402
from bake.shared import keys as keys_of, paths as store_paths  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_ground.json')


class Rows(unittest.TestCase):
    def setUp(self):
        self.saved = rg.rr.text_hash
        rg.rr.text_hash = lambda mm, i: 'h'

    def tearDown(self):
        rg.rr.text_hash = self.saved

    def test_plan(self):
        readings = {'k:1': {'text_hash': 'h', 'features': [
            ['ambience', 'particles', 'drips', 'stated', 'water drips'],
            ['ground', 'cover', {'kind': 'snow', 'amount': 'deep'}, 'implied', 'deep drifts'],
            ['ground', 'cover', 'mud', 'guess', 'none']]}}
        rooms, report = rg.plan({1: {'terrain': 'INDOORS'}}, {'k:1': 1}, readings)
        self.assertEqual(rooms['k:1']['particles']['kind'], 'drips')
        self.assertEqual(rooms['k:1']['particles']['family'], 'drips')
        self.assertEqual(rooms['k:1']['ground_cover'], {'kind': 'snow', 'amount': 'deep', 'family': 'snow', 'origin': 'reading',
                                                        'evidence': rooms['k:1']['ground_cover']['evidence']})
        self.assertEqual(report['counts']['ground_cover: not quoted'], 1)


class Families(unittest.TestCase):
    """The readers' words sorted into the drawn families: the first word that names one wins, the longer match at a
    word; walls, marks and the weather's rain are not drawn (moved here with the words from place_cover_smoke.gd)."""
    def test_cover(self):
        table = rg.families()
        cover = {"snow": "snow", "fallen_leaves": "leaves", "moss_on_boulders": "moss", "ice-cold_water": "puddle",
                 "ice": "frost", "rocks_washed_ashore_along_the_north": "stones", "washed-out_soil_with_exposed_roots": "earth",
                 "mud_and_rubble": "mud", "bones,_rinds_and_rotting_flesh": "bones", "pine_needles_and_moss": "leaves",
                 "blood_streaks_on_walls": "", "hoof_and_boot_tracks": "", "thick_cobwebs": "", "puddles": "puddle",
                 "bat_guano": "filth", "driftwood_and_seaweed": "twigs", "trampled_grass": "grass", "ash": "ash"}
        for kind, family in cover.items():
            self.assertEqual(rg.family_in(kind, *table['ground_cover']), family, kind)
        air = {"drips": "drips", "spray": "spray", "falling_leaves": "leaves", "embers": "embers", "pollen": "motes",
               "snow": "snow", "ash": "ash", "rain": "", "smoke": "", "smoke_plume_south": "", "bubbles": "",
               "stray_beams_of_light": ""}
        for kind, family in air.items():
            self.assertEqual(rg.family_in(kind, *table['particles']), family, kind)


class StatedGround(unittest.TestCase):
    def test_a_stated_verdict_on_the_ground_or_still_water_is_cover_and_the_ground_itself_is_not(self):
        table = rg.families()['ground_cover']
        moss = {'verdicts': {'ground': ['moss', 'stated', 'thick, green moss']}, 'features': [['water', 'kind', 'puddle', 'stated', 'a foot of water']]}
        self.assertEqual(rg.stated_ground(moss, table)['family'], 'moss')
        grass = {'verdicts': {'ground': ['grass', 'stated', 'short grass']}, 'features': [['water', 'kind', 'puddle', 'stated', 'a puddle']]}
        self.assertEqual(rg.stated_ground(grass, table)['family'], 'puddle')
        self.assertIsNone(rg.stated_ground({'verdicts': {'ground': ['moss', 'implied', '']}}, table))


class Dripping(unittest.TestCase):
    def test_water_dripping_or_trickling_in_the_words_is_drips(self):
        self.assertIn('trickles', rg.dripping('It is narrow. Water trickles in through narrow fissures in the roof. Torches line the walls.'))
        self.assertEqual(rg.dripping('A dry hall with a fine floor.'), '')


class Shipped(unittest.TestCase):
    def test_shape(self):
        rooms = json.load(open(LAYER, encoding='utf-8'))['rooms']
        self.assertTrue(rooms)
        table = rg.families()
        for key, entry in rooms.items():
            self.assertLessEqual(set(entry), {'particles', 'ground_cover'}, key)
            for field, value in entry.items():
                named = rg.family_in(value['kind'], *table[field])
                if named == 'drips' and not value.get('family'):
                    self.assertTrue(value['evidence'].endswith(rg.WITHHELD_OPEN_SKY), key)
                else:
                    self.assertEqual(value.get('family', ''), named, key)
                self.assertTrue(value['kind'] and value['origin'] == 'reading', key)
                self.assertTrue(value['evidence'].startswith('reading (tools/readings_ground.py, Y.12)'), key)

    def test_the_layer_passes_the_overlay_loader(self):
        candidate = overlay_load.load_json(LAYER)
        read = overlay_load.read_file(candidate, LAYER, {}, [])
        self.assertTrue(read['rooms'])

    def test_drips_are_drawn_exactly_where_something_is_overhead(self):
        if not os.path.exists(store_paths.map_path()):
            self.skipTest('no map')
        rooms = json.load(open(LAYER, encoding='utf-8'))['rooms']
        mm = rg.sky.stamp(rg.rr.load(store_paths.map_path()))
        keys = keys_of.overlay_keys(mm)
        table = rg.families()['particles']
        seen = {'drawn': 0, 'withheld': 0}
        for i, room in mm.items():
            entry = rooms.get(keys.get(i), {}).get('particles')
            if not entry or not rg.family_in(entry['kind'], *table) == 'drips':
                continue
            covered = rg.sky.covered(rg.sky.of_room(room))
            self.assertEqual(entry.get('family') == 'drips', covered, keys[i])
            self.assertEqual(rg.withheld(entry, table), not covered, keys[i])
            self.assertEqual(entry['evidence'].endswith(rg.WITHHELD_OPEN_SKY), not covered, keys[i])
            seen['drawn' if covered else 'withheld'] += 1
        self.assertTrue(seen['drawn'] and seen['withheld'], seen)


if __name__ == '__main__':
    unittest.main()
