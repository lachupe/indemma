"""tools/readings_place.py (TODO FIX.73, first step: data only): the readings' piers, jetties, docks, landings and quays
as data/overlays/readings_place.json. Pins the deck from the ground, the kinds, the water sides from the grid, and the
shipped layer's shape.
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_place as rp  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_place.json')


class Plan(unittest.TestCase):
    def test_deck(self):
        self.assertEqual(rp.deck_of('pier', 'boards'), 'planks')
        self.assertEqual(rp.deck_of('quay', 'flagstones'), 'stone')
        self.assertEqual(rp.deck_of('quay', ''), 'stone')
        self.assertEqual(rp.deck_of('landing', 'grass'), 'planks')
        self.assertIn('planks', rp.BUILT)
        self.assertNotIn('rock', rp.BUILT)
        self.assertEqual(rp.deck_of('dock', 'logs'), 'logs')
        self.assertEqual(rp.deck_of('dock', 'planks', 'Ruined Log Dock . A huge wooden dock, built from heavy logs'), 'logs')
        self.assertEqual(rp.deck_of('quay', 'logs'), 'planks')

    def test_ruined(self):
        mm = {1: {'at': [0, 0, 0], 'terrain': 'ROAD', 'exs': {}, 'name': 'A Disused Dock',
                  'desc': 'You pick your way over the rotten planks.'},
              2: {'at': [3, 0, 0], 'terrain': 'CITY', 'exs': {}, 'name': 'Fish Quay', 'desc': 'The quay is busy.'}}
        old = rp.rr.text_hash
        rp.rr.text_hash = lambda mm, i: 'h'
        try:
            row = lambda kind: {'features': [['place', 'kind', kind, 'stated', kind]], 'verdicts': {'ground': ['planks']},
                                'text_hash': 'h'}
            rooms, report = rp.plan(mm, {'a': 1, 'b': 2}, {'a': row('dock'), 'b': row('quay')})
        finally:
            rp.rr.text_hash = old
        self.assertTrue(rooms['a']['waterfront']['ruined'])
        self.assertIn('"Disused", "rotten"', rooms['a']['waterfront']['evidence'])
        self.assertNotIn('ruined', rooms['b']['waterfront'])
        self.assertEqual(report['counts']['ruined'], 1)

    def test_what_a_room_stands_on(self):
        def reading(stance, basis, kind):
            return {'features': [['place', 'kind', kind, 'stated', kind]] if kind else [],
                    'verdicts': {'stance': [stance, basis, 'the words']}, 'text_hash': 'h'}
        cases = {'tower': (reading('aloft_built', 'stated', 'tower_top'), 'building'),
                 'roof': (reading('rooftop', 'implied', ''), 'building'),
                 'flet': (reading('aloft_tree', 'stated', 'flet'), 'tree'),
                 'deck': (reading('on_water', 'implied', 'ship'), 'ship'),
                 'branch': (reading('aloft_tree', 'stated', 'tree_canopy'), None),
                 'guess': (reading('aloft_built', 'context', 'tower_top'), None),
                 'boat': (reading('on_water', 'implied', ''), None),
                 'field': (reading('ground', 'stated', 'platform'), None)}
        mm = {i: {'at': [3 * i, 0, 0], 'terrain': 'INDOORS', 'exs': {}, 'name': 'R', 'desc': 'D.'} for i in range(len(cases))}
        old = rp.rr.text_hash
        rp.rr.text_hash = lambda mm, i: 'h'
        try:
            rooms, _ = rp.plan(mm, {key: i for i, key in enumerate(cases)}, {key: case[0] for key, case in cases.items()})
        finally:
            rp.rr.text_hash = old
        self.assertEqual({key: (rooms.get(key, {}).get('stands_on') or {}).get('on') for key in cases},
                         {key: case[1] for key, case in cases.items()})
        self.assertIn('the words', rooms['tower']['stands_on']['evidence'])

    def test_water_sides(self):
        mm = {1: {'at': [0, 0, 0], 'terrain': 'CITY', 'exs': {'e': [3]}}, 2: {'at': [-1, 0, 0], 'terrain': 'WATER', 'exs': {}},
              3: {'at': [5, 5, 0], 'terrain': 'SHALLOW', 'exs': {}}}
        cells = {tuple(r['at']): i for i, r in mm.items()}
        self.assertEqual(rp.water_sides(mm, cells, 1, rp.ways_through(mm)), ['north', 'east', 'south', 'west'])
        mm[4] = {'at': [0, 1, 0], 'terrain': 'CITY', 'exs': {}}
        mm[5] = {'at': [9, 9, 0], 'terrain': 'CITY', 'exs': {'n': [1]}}
        cells = {tuple(r['at']): i for i, r in mm.items()}
        self.assertEqual(rp.water_sides(mm, cells, 1, rp.ways_through(mm)), ['east', 'west'])

    def test_landings_left_out(self):
        def reading(ground):
            return {'features': [['place', 'kind', 'landing', 'stated', 'a landing']], 'verdicts': {'ground': [ground]}}
        mm = {1: {'at': [0, 0, 0], 'terrain': 'FIELD', 'exs': {}, 'name': 'L', 'desc': 'A wooden landing.'},
              2: {'at': [3, 0, 0], 'terrain': 'INDOORS', 'exs': {}, 'name': 'L', 'desc': 'A staircase leads up from the landing.'},
              3: {'at': [6, 0, 0], 'terrain': 'FIELD', 'exs': {}, 'name': 'L', 'desc': 'Pebbles cover a landing place.'}}
        old = rp.rr.text_hash
        rp.rr.text_hash = lambda mm, i: 'h'
        try:
            readings = {'a': dict(reading('planks'), text_hash='h'), 'b': dict(reading('flagstones'), text_hash='h'),
                        'c': dict(reading('pebbles'), text_hash='h')}
            rooms, _ = rp.plan(mm, {'a': 1, 'b': 2, 'c': 3}, readings)
        finally:
            rp.rr.text_hash = old
        self.assertEqual(sorted(rooms), ['a'])


class Shipped(unittest.TestCase):
    def test_shape(self):
        rooms = json.load(open(LAYER, encoding='utf-8'))['rooms']
        self.assertTrue(rooms)
        for key, entry in rooms.items():
            if 'stands_on' in entry:
                self.assertIn(entry['stands_on']['on'], ('building', 'tree', 'ship'), key)
                self.assertTrue(entry['stands_on']['evidence'].startswith('reading (tools/readings_place.py, FIX.2048)'), key)
            if 'waterfront' not in entry:
                continue
            w = entry['waterfront']
            self.assertIn(w['kind'], ('pier', 'jetty', 'dock', 'landing', 'quay'), key)
            self.assertIn(w['deck'], ('planks', 'logs', 'stone'), key)
            self.assertIn(w.get('ruined', False), (True, False), key)
            self.assertTrue(w['evidence'].startswith('reading (tools/readings_place.py, FIX.73)'), key)
        fronts = [entry['waterfront'] for entry in rooms.values() if 'waterfront' in entry]
        self.assertEqual(sum(1 for w in fronts if w['kind'] == 'quay' and w['deck'] == 'planks'), 12)
        self.assertEqual(sum(1 for w in fronts if w.get('ruined')), 3)


if __name__ == '__main__':
    unittest.main()
