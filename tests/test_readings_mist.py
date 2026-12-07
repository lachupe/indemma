"""tools/readings_mist.py (TODO Y.11, first step: data only): the readings' misty places as the shipped layer
data/overlays/readings_mist.json.

Synthetic rooms pin what is drawn (mist, fog) and what is not (dust, smoke, steam, haze), the `where` to sides, the
open-sky guard, one-room noise and the thicker density winning a place; the shipped layer is checked for what it may
hold: only `mist` with density 0.15 or 0.30, sides "all", "water" or compass sides, and its evidence.
"""
# reads: world
import json
import os
import sys
import unittest
import collections

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_mist as rm  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_mist.json')


def room(exits, terrain='FIELD', area='moor'):
    return {'terrain': terrain, 'area': area, 'flags': {'sundeath': ''}, 'exs': {'n': exits}}


def reading(kind='mist', density='light', where='everywhere', basis='stated'):
    return {'text_hash': 'h', 'verdicts': {'sky': ['open', 'stated']},
            'features': [['ambience', 'fog', {'kind': kind, 'density': density, 'where': where}, basis, 'the quote']]}


class Plan(unittest.TestCase):
    def setUp(self):
        self.saved = rm.rr.text_hash
        rm.rr.text_hash = lambda mm, i: 'h'

    def tearDown(self):
        rm.rr.text_hash = self.saved

    def run_plan(self, mm, readings):
        return rm.plan(mm, {'k:%d' % i: i for i in mm}, {'k:%d' % i: r for i, r in readings.items()})

    def test_place_takes_the_thicker(self):
        mm = {1: room([2]), 2: room([1])}
        rooms, _ = self.run_plan(mm, {1: reading(density='thick'), 2: reading(where='over_water')})
        self.assertEqual(rooms['k:1']['mist']['density'], 0.30)
        self.assertEqual(rooms['k:2']['mist']['density'], 0.30)
        self.assertEqual(rooms['k:2']['mist']['sides'], 'water')
        self.assertIn('Y.11', rooms['k:1']['mist']['evidence'])

    def test_not_drawn_kinds(self):
        count = collections.Counter()
        for kind in ('dust', 'smoke', 'steam', 'haze'):
            self.assertIsNone(rm.misty_row(reading(kind=kind), count))
        self.assertEqual(count['not drawn as sheets: dust'], 1)
        self.assertIsNone(rm.misty_row(reading(basis='guess'), count))

    def test_where(self):
        self.assertEqual(rm.sides_of('ground'), 'all')
        self.assertEqual(rm.sides_of('east'), ['east'])
        self.assertEqual(rm.sides_of('south and east'), ['east', 'south'])
        self.assertEqual(rm.sides_of('southeast'), ['east', 'south'])
        self.assertIsNone(rm.sides_of('over the peaks'))

    def test_one_room_and_roofs(self):
        mm = {1: room([2]), 2: room([1], terrain='INDOORS')}
        rooms, report = self.run_plan(mm, {1: reading(), 2: reading()})
        self.assertEqual(rooms, {})
        self.assertEqual(report['counts']['under a roof or rock (no sheets there)'], 1)
        self.assertEqual(report['counts']['a place of one room (noise outdoors)'], 1)


class Shipped(unittest.TestCase):
    def test_bounds(self):
        rooms = json.load(open(LAYER, encoding='utf-8'))['rooms']
        self.assertGreater(len(rooms), 100)
        for key, entry in rooms.items():
            self.assertEqual(set(entry), {'mist'}, key)
            mist = entry['mist']
            self.assertIn(mist['density'], (0.15, 0.30), key)
            self.assertTrue(mist['sides'] in ('all', 'water') or set(mist['sides']) <= set(rm.SIDES), key)
            self.assertTrue(mist['evidence'].startswith('reading (tools/readings_mist.py, Y.11)'), key)


if __name__ == '__main__':
    unittest.main()
