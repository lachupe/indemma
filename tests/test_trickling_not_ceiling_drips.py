"""FIX.1131: drips fall from above, so a drips particle needs something overhead. Under the open sky neither the words
("Water trickles from many tiny gullies") nor a reader's drips row draws it; under a roof or rock both do.
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_ground as rg  # noqa: E402

WORDS = 'Water trickles from many tiny gullies, meeting to form a small stream.'
ROW = [['ambience', 'particles', 'drips', 'stated', 'water drips']]


class Overhead(unittest.TestCase):
    def setUp(self):
        self.saved = rg.rr.text_hash
        rg.rr.text_hash = lambda mm, i: 'h'

    def tearDown(self):
        rg.rr.text_hash = self.saved

    def particles(self, terrain, features, desc=''):
        mm = {1: {'terrain': terrain, 'desc': desc}}
        rooms, report = rg.plan(mm, {'k:1': 1}, {'k:1': {'text_hash': 'h', 'features': features}})
        return rooms.get('k:1', {}).get('particles'), report

    def test_words_under_the_open_sky_draw_no_drips(self):
        entry, report = self.particles('FIELD', [], WORDS)
        self.assertNotIn('family', entry)
        self.assertEqual(entry['kind'], 'drips')
        self.assertTrue(rg.withheld(entry, rg.families()['particles']))
        self.assertTrue(entry['evidence'].endswith(rg.WITHHELD_OPEN_SKY))
        self.assertIn('words', entry['evidence'])
        self.assertEqual(report['counts']['particles: drips under the open sky (nothing overhead, not drawn)'], 1)

    def test_a_reader_row_under_the_open_sky_draws_no_drips(self):
        entry, _ = self.particles('FOREST', ROW)
        self.assertNotIn('family', entry)
        self.assertEqual(entry['kind'], 'drips')

    def test_words_under_rock_keep_drips(self):
        entry, _ = self.particles('CAVERN', [], WORDS)
        self.assertEqual(entry['family'], 'drips')
        self.assertFalse(rg.withheld(entry, rg.families()['particles']))

    def test_a_reader_row_under_a_roof_keeps_drips(self):
        entry, _ = self.particles('INDOORS', ROW)
        self.assertEqual(entry['family'], 'drips')
        self.assertFalse(rg.withheld(entry, rg.families()['particles']))


if __name__ == '__main__':
    unittest.main()
