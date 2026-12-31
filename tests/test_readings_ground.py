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

from bake.cave_shell import rooms as room_data  # noqa: E402
from bake.inputs import overlay_layer  # noqa: E402
from bake.layout_py import overlay_load  # noqa: E402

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
        rooms, report = rg.plan({1: {'terrain': 'INDOORS'}}, {'k:1': 1}, readings, lambda i: 'roofed')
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


class IceFloor(unittest.TestCase):
    def setUp(self):
        self.saved = rg.rr.text_hash
        rg.rr.text_hash = lambda mm, i: 'h'

    def tearDown(self):
        rg.rr.text_hash = self.saved

    def cover(self, kind, ice, row=True):
        reading = {'text_hash': 'h', 'features': [['ground', 'cover', kind, 'stated', kind]]} if row else \
            {'text_hash': 'h', 'verdicts': {'ground': [kind, 'stated', kind]}}
        rooms, _ = rg.plan({1: {}}, {'k:1': 1}, {'k:1': reading}, lambda i: 'roofed', ice=ice)
        return rooms['k:1']['ground_cover']

    def test_ice_on_a_floor_drawn_as_ice_is_the_floor_itself_and_no_cover_lies_on_it(self):
        for row in (True, False):
            entry = self.cover('ice', {'1'}, row)
            self.assertNotIn('family', entry, row)
            self.assertEqual(entry['kind'], 'ice')
            self.assertTrue(entry['evidence'].endswith(rg.WITHHELD_ICE_FLOOR), entry)

    def test_frost_rime_and_snow_lie_on_an_ice_floor(self):
        for kind, family in (('frost', 'frost'), ('crusty_rime', 'frost'), ('snow', 'snow'), ('ice_and_snow', 'frost')):
            self.assertEqual(self.cover(kind, {'1'})['family'], family, kind)

    def test_ice_on_any_other_floor_is_drawn(self):
        self.assertEqual(self.cover('ice', set())['family'], 'frost')


ICE_FLOOR_WORDS = {'1': 'The walls of this cave are solid ice.', '2': 'A dry cave of grey rock.',
                   '3': 'The walls of this cave are solid ice.'}


class ShellIceFloors(unittest.TestCase):
    def test_the_floor_is_ice_where_the_shell_draws_the_room_and_its_words_make_it_ice(self):
        rows = {k: [int(k) * 4, 0, 0, 1, 1, 0, 1.0, 0, 'underground', 'CAVERN'] for k in ICE_FLOOR_WORDS}
        names = {k: {'name': 'A Cave', 'desc': desc} for k, desc in ICE_FLOOR_WORDS.items()}
        forms = {'1': 'natural', '2': 'natural', '3': 'built'}
        rooms = room_data.frame_rooms({'edges': {}}, rows, names, {}, forms.__getitem__, lambda k: False, [])
        self.assertEqual(room_data.ice_floor_rooms(rooms, names), {'1'})


class PilotFinish(unittest.TestCase):
    def test_a_hand_finish_overrides_what_is_found_and_built_holds_a_room_to_its_kit(self):
        rows = {k: [int(k) * 4, 0, 0, 1, 1, 0, 1.0, 0, 'underground', 'CAVERN'] for k in '1234'}
        names = {k: {'name': 'A Cave', 'desc': 'A dry cave of grey rock.'} for k in rows}
        forms = {'1': 'natural', '2': 'natural', '3': 'built', '4': 'built'}
        pilot = {'finish': {'built': ['2'], 'rough': ['3']}}
        rooms = room_data.frame_rooms({'edges': {}}, rows, names, pilot, forms.__getitem__, lambda k: False, [])
        self.assertEqual({k: r.owner for k, r in rooms.items()}, {'1': 'natural', '2': 'built', '3': 'rough', '4': 'built'})


class Dripping(unittest.TestCase):
    def test_water_from_overhead_in_the_words_is_drips(self):
        self.assertIn('trickles', rg.dripping('It is narrow. Water trickles in through narrow fissures in the roof. Torches line the walls.'))
        self.assertEqual(rg.dripping('A dry hall with a fine floor.'), '')
        self.assertEqual(rg.dripping('Water trickles over the floor. The roof is sound.'), '')


class Shipped(unittest.TestCase):
    def test_shape(self):
        rooms = json.load(open(LAYER, encoding='utf-8'))['rooms']
        self.assertTrue(rooms)
        table = rg.families()
        for key, entry in rooms.items():
            self.assertLessEqual(set(entry), {'particles', 'ground_cover'}, key)
            for field, value in entry.items():
                named = rg.family_in(value['kind'], *table[field])
                if value['evidence'].endswith(rg.WITHHELD_ICE_FLOOR):
                    self.assertNotIn('family', value, key)
                    self.assertTrue(rg.ice_itself(value['kind'], *table[field]), key)
                elif named == 'drips' and not value.get('family'):
                    self.assertTrue(value['evidence'].endswith((rg.WITHHELD_OPEN_SKY, rg.WITHHELD_WORDS)), key)
                else:
                    self.assertEqual(value.get('family', ''), named, key)
                self.assertTrue(value['kind'] and value['origin'] == 'reading', key)
                self.assertTrue(value['evidence'].startswith('reading (tools/readings_ground.py, Y.12)'), key)

    def test_the_shipped_file_is_what_a_plain_run_writes(self):
        rooms, report = rg.build(rg.store_paths.map_path(), rg.rr.READINGS)
        with open(LAYER, encoding='utf-8') as handle:
            self.assertEqual(overlay_layer.text(rg.layer(rooms, report)), handle.read())

    def test_the_layer_passes_the_overlay_loader(self):
        candidate = overlay_load.load_json(LAYER)
        read = overlay_load.read_file(candidate, LAYER, {}, [])
        self.assertTrue(read['rooms'])


if __name__ == '__main__':
    unittest.main()
