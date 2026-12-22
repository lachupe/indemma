"""FIX.1131: drips fall from above, so a drips particle needs something drawn overhead. In a room drawn under the open sky
neither the words ("Water trickles from many tiny gullies") nor a reader's drips row draws it; in a room drawn under a roof
or rock both do, whatever the room's own sky or terrain say. Each made-up room's expected answer is stated here by hand.
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_ground as rg  # noqa: E402

from bake.room_rules.room_facts import overlay as room_overlay  # noqa: E402
from bake.tools import room_facts_fixture as fixture  # noqa: E402

WORDS = 'Water trickles from many tiny gullies, meeting to form a small stream.'
ROW = [['ambience', 'particles', 'drips', 'stated', 'water drips']]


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

    def assert_withheld(self, entry):
        self.assertNotIn('family', entry)
        self.assertEqual(entry['kind'], 'drips')
        self.assertTrue(rg.withheld(entry, rg.families()['particles']))
        self.assertTrue(entry['evidence'].endswith(rg.WITHHELD_OPEN_SKY))

    def test_words_under_the_open_sky_draw_no_drips(self):
        entry, report = self.particles('FIELD', [], WORDS)
        self.assert_withheld(entry)
        self.assertIn('words', entry['evidence'])
        self.assertEqual(report['counts']['particles: drips under the open sky (nothing overhead, not drawn)'], 1)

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


if __name__ == '__main__':
    unittest.main()
