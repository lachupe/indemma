"""FIX.1131: drips fall from above, so a drips particle needs something drawn overhead and words that say water drips or
falls from there. In a room drawn under the open sky neither the words nor a reader's drips row draws it; in a room drawn
under a roof or rock both do, whatever the room's own sky or terrain say, unless the water only trickles over the ground,
down a wall or out of a pipe. Each made-up room's expected answer is stated here by hand.
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_ground as rg  # noqa: E402

from bake.room_rules.room_facts import overlay as room_overlay  # noqa: E402
from bake.tools import room_facts_fixture as fixture  # noqa: E402

WORDS = 'Water drips from somewhere above and gathers in a small pool.'
ROW = [['ambience', 'particles', 'drips', 'stated', 'water drips']]
OVERHEAD = (
    'Water drips slowly into a grey pool.',
    'The dripping of water echoes from the walls.',
    'Water trickles in through narrow fissures in the roof above your head.',
    'A constant trickle of rank water comes from above.',
    'The roof has cracks in it that allow water to seep in.',
    'There are stalactites in the ceiling where water slowly seeps in.',
)
DROPS_A_READER_NAMED = (
    'Now and then a drop falls to the floor.',
    'Water is dropping from the ceiling.',
    'Water oozes from the ceiling.',
    'From cracks in the ceiling, tiny rivulets of water come seeping down.',
    'A crack in the dome above has allowed some of the water to fall on the floor.',
    'Water falls harmlessly to the floor.',
    'The walls and ceiling are very wet, and moisture falls all around.',
)
NOT_OVERHEAD = (
    'Water trickles from many tiny gullies, meeting to form a small stream.',
    'A tiny trickle of water creeps southward across the sloping floor.',
    'Brown water trickles down the moist walls.',
    'A trickle of water dribbles from a pipe in the west wall.',
    'Moisture seeps in through cracks in the walls.',
    'The sound of trickling water can be heard from the east.',
    'Above you, a soft blue light trickles down from the ceiling.',
    'Water drips down the walls.',
    'Dark liquid drips slowly down the northern rock face.',
    'A few dripstone columns stand by the water.',
)


def row(quote):
    return [['ambience', 'particles', 'drips', 'implied', quote]]


class Overhead(unittest.TestCase):
    def setUp(self):
        self.saved = rg.rr.text_hash
        rg.rr.text_hash = lambda mm, i: 'h'

    def tearDown(self):
        rg.rr.text_hash = self.saved

    def particles(self, terrain, features, desc='', stated=None):
        given = {'rooms': {'1': {'fields': {'terrain': [terrain]}}}, 'overlay': {'rooms': {'1': stated} if stated else {}}}
        drawn = rg.drawn_sky_of(fixture.catalogue_of(given), room_overlay.Overlay(fixture.overlay_data(given), {}))
        mm = {1: {'terrain': terrain, 'desc': desc}}
        rooms, report = rg.plan(mm, {'k:1': 1}, {'k:1': {'text_hash': 'h', 'features': features}}, lambda i: drawn(str(i)))
        return rooms.get('k:1', {}).get('particles'), report

    def assert_drawn(self, entry):
        self.assertEqual(entry['family'], 'drips')
        self.assertFalse(rg.withheld(entry, rg.families()['particles']))

    def assert_withheld(self, entry, why=rg.WITHHELD_OPEN_SKY):
        self.assertNotIn('family', entry)
        self.assertEqual(entry['kind'], 'drips')
        self.assertTrue(rg.withheld(entry, rg.families()['particles']))
        self.assertTrue(entry['evidence'].endswith(why))

    def test_words_under_the_open_sky_draw_no_drips(self):
        entry, report = self.particles('FIELD', [], WORDS)
        self.assert_withheld(entry)
        self.assertIn('words', entry['evidence'])
        self.assertEqual(report['counts']['particles: drips' + rg.WITHHELD_OPEN_SKY], 1)

    def test_a_reader_row_under_the_open_sky_draws_no_drips(self):
        entry, _ = self.particles('FOREST', ROW)
        self.assert_withheld(entry)

    def test_words_under_rock_keep_drips(self):
        entry, _ = self.particles('CAVERN', [], WORDS)
        self.assert_drawn(entry)

    def test_a_reader_row_under_a_roof_keeps_drips(self):
        entry, _ = self.particles('INDOORS', ROW)
        self.assert_drawn(entry)

    def test_a_cavern_with_open_sky_but_a_drawn_rock_ceiling_keeps_drips(self):
        entry, _ = self.particles('CAVERN', ROW, stated={'sky': 'open', 'look_sky': 'underground'})
        self.assert_drawn(entry)

    def test_an_outdoor_room_drawn_roofed_keeps_drips(self):
        entry, _ = self.particles('FIELD', [], WORDS, stated={'look_sky': 'roofed'})
        self.assert_drawn(entry)

    def test_a_roofed_room_drawn_open_draws_no_drips(self):
        entry, _ = self.particles('INDOORS', ROW, stated={'look_sky': 'open'})
        self.assert_withheld(entry)

    def test_words_about_water_from_overhead_draw_drips_under_rock(self):
        for words in OVERHEAD:
            self.assert_drawn(self.particles('CAVERN', [], words)[0])
        for words in OVERHEAD + DROPS_A_READER_NAMED:
            self.assert_drawn(self.particles('CAVERN', row('dampness'), words)[0])

    def test_water_that_only_trickles_draws_no_drips_under_rock(self):
        for words in NOT_OVERHEAD:
            self.assertIsNone(self.particles('CAVERN', [], words)[0], words)
            self.assert_withheld(self.particles('CAVERN', row(words[:20]), words)[0], rg.WITHHELD_WORDS)

    def test_a_kind_that_only_trickles_is_no_drips(self):
        table = rg.families()['particles']
        self.assertEqual(rg.family_in('trickle_of_water', *table), '')
        self.assertEqual(rg.family_in('water_drops', *table), 'drips')


if __name__ == '__main__':
    unittest.main()
