"""tools/readings_ceilings.py (TODO FEAT.18, step 1): the cloud room heights' proposals as the shipped layer
data/overlays/readings_ceilings.json: a number is written as proposed with its provenance, a room without one is left
out, and the shipped layer is what the tool writes from the proposals today."""
import collections
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_ceilings as rc  # noqa: E402


class Plan(unittest.TestCase):
    def test_plan(self):
        rooms, counts = rc.plan({
            'mume:1': {'ceiling_rise': 14.0, 'evidence': 'cloud room heights, h1: stated "sixty feet high"',
                       'ceiling': {'verdict': 'very_high', 'basis': 'stated', 'hall': 'h1', 'told': 'sixty feet high',
                                   'told_m': 18.3, 'clamped': True}},
            'mume:2': {'ceiling_rise': 14.0, 'evidence': 'e', 'ceiling': {'verdict': 'very_high', 'basis': 'stated', 'hall': 'h1'}},
            'mume:3': {'evidence': 'e', 'ceiling': {'verdict': 'low', 'basis': 'stated', 'hall': 'h3', 'drawable': False}},
            'mume:4': {'ceiling_rise': 25.0, 'evidence': 'e', 'ceiling': {'verdict': 'very_high'}},
            'mume:5': {'ceiling_rise': 14.0, 'evidence': 'e', 'ceiling': {'verdict': 'out_of_sight', 'basis': 'implied', 'hall': 'h5'}},
        })
        self.assertEqual(sorted(rooms), ['mume:1', 'mume:2', 'mume:5'])
        self.assertEqual(sorted(rooms['mume:5']), ['ceiling_hall', 'ceiling_unseen', 'note'])
        self.assertEqual(rooms['mume:1']['ceiling_rise'], rooms['mume:2']['ceiling_rise'])
        self.assertEqual(rooms['mume:1']['ceiling_hall'], 'h1')
        note = rooms['mume:1']['note']
        self.assertTrue(note.startswith(rc.NOTE))
        for part in ('very_high stated', 'told "sixty feet high" (18.3 m), clamped', 'hall h1', '"sixty feet high"'):
            self.assertIn(part, note)
        self.assertEqual(counts['left out, no number: low'], 1)
        self.assertEqual(counts['left out, a rise outside 0 to 20'], 1)

    def test_a_cave_hall_takes_one_roof_the_highest_any_of_its_rooms_has(self):
        def rise(value):
            return {'ceiling_rise': value, 'ceiling_hall': 'h1', 'note': 'n'}
        dark = {'ceiling_unseen': True, 'ceiling_hall': 'h2', 'note': 'n'}
        told = round(10 - rc.CAVE_KIND, 1)
        for held, want in (([rise(2.0), None], told), ([rise(9.0), None], 9.0), ([None, None], told), ([dark, None], None)):
            keys = ['mume:%d' % i for i in range(len(held))]
            rooms = {key: row for key, row in zip(keys, held, strict=True) if row}
            out, _counts = rc.with_cave_roofs(rooms, collections.Counter(), {'cave1': {'rooms': keys, 'roof': 10, 'evidence': '"lofty"'}})
            for key in keys:
                self.assertEqual(out[key].get('ceiling_rise'), want, held)
                self.assertEqual(bool(out[key].get('ceiling_unseen')), want is None, held)
                self.assertEqual(out[key]['ceiling_hall'], rooms.get(key, {}).get('ceiling_hall', 'cave1'))
            self.assertEqual({key: row for key, row in rooms.items() if row is dark}, {key: out[key] for key in rooms if rooms[key] is dark})

    def test_a_hall_that_is_only_wide_gets_no_roof(self):
        out, _counts = rc.with_cave_roofs({}, collections.Counter(), {'cave1': {'rooms': ['mume:1'], 'wide': True, 'evidence': '"wide"'}})
        self.assertEqual(out, {})

    def test_shipped_layer(self):
        with open(rc.PROPOSALS, encoding='utf-8') as handle:
            rooms, counts = rc.plan(json.load(handle)['rooms'])
        with open(rc.SIZES, encoding='utf-8') as handle:
            rooms, counts = rc.with_cave_roofs(rooms, counts, json.load(handle)['halls'])
        with open(rc.LAYER, encoding='utf-8') as handle:
            layer = json.load(handle)
        self.assertEqual(layer, json.loads(json.dumps(rc.layer_of(rooms, counts))))
        self.assertTrue(layer['rooms'])
        for key, entry in layer['rooms'].items():
            if 'ceiling_unseen' in entry:
                self.assertEqual(sorted(entry), ['ceiling_hall', 'ceiling_unseen', 'note'], key)
                self.assertIs(entry['ceiling_unseen'], True, key)
                self.assertIn('out_of_sight', entry['note'], key)
                continue
            self.assertEqual(sorted(entry), ['ceiling_hall', 'ceiling_rise', 'note'], key)
            self.assertNotIn(': out_of_sight', entry['note'], key)
            self.assertTrue(rc.RISE[0] <= entry['ceiling_rise'] <= rc.RISE[1], key)


if __name__ == '__main__':
    unittest.main()
