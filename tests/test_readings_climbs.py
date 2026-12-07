"""tools/readings_climbs.py (TODO FIX.125, P4): the readings' ways up and down in the open as the shipped layer
data/overlays/readings_climbs.json.

Small synthetic maps pin which pairs are written (side by side on the grid, outdoors, under the open sky) and which are
left out and why (indoors, water, a town, a ladder, a climb of another layer, joined along the ground), the rise from
the grades with its least, and the kind only from a quoted way; the shipped layer is checked for its format, its
origin, and the two pairs the user named (7051 under 7027, 6464 under 6465).

    python3 -m unittest tests/test_readings_climbs.py
"""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_climbs as rc  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_climbs.json')
CLIMB_RISE = (0.3, 13.8)                              # OverlaySchema.CLIMB_RISE
CLIMB_KINDS = ('path', 'stairs', 'slope', 'bank')     # OverlaySchema.CLIMB_KINDS


def room(at, exs, terrain='HILLS', name='Room', load=(), xf=None):
    return {'name': name, 'terrain': terrain, 'at': list(at), 'exs': exs, 'xf': xf or {}, 'load': list(load)}


def reading(sky='open', rises=(), exits=None, **verdicts):
    v = {'sky': [sky, 'context'], 'indoors': [False, 'context'], 'up_a_tree': [False, 'context'],
         'storey': [0, 'context']}
    v.update(verdicts)
    return {'verdicts': v, 'rises': [list(r) for r in rises], 'exits': exits or {}}


def pair(low=None, high=None, lower_terrain='HILLS', upper_terrain='HILLS', upper_at=(1, 0, 0), lower_exs=None,
         lower_load=()):
    """A lower room 1 at the origin with a way up to room 2 east of it, and their readings."""
    mm = {1: room((0, 0, 0), lower_exs or {'u': [2]}, lower_terrain, 'Below', lower_load),
          2: room(upper_at, {'d': [1]}, upper_terrain, 'Above')}
    keys = {1: 'k:1', 2: 'k:2'}
    readings = {'k:1': low if low is not None else reading(), 'k:2': high if high is not None else reading()}
    return mm, keys, readings


def plan(mm, keys, readings, said=None, climbs=None):
    return rc.plan(mm, keys, readings, said or {}, climbs or {}, current=lambda i, r: True)


class Plan(unittest.TestCase):
    def test_a_pair_in_the_open_is_written_on_the_lower_room(self):
        rooms, report = plan(*pair(reading(rises=[('up', '++', 'stated', 'a steep climb')])))
        self.assertEqual(list(rooms), ['k:1'])
        climb = rooms['k:1']['climb']
        self.assertEqual(climb['rise'], 4.6)
        self.assertEqual(climb['origin'], 'reading')
        self.assertNotIn('kind', climb)
        self.assertIn('"a steep climb"', climb['evidence'])
        self.assertEqual(report['written'], 1)

    def test_the_rise_is_the_largest_grade_of_either_end_and_never_under_the_least(self):
        rooms, _ = plan(*pair(reading(rises=[('up', '+', 'context', 'exit:up')]),
                              reading(rises=[('down', '--', 'stated', 'far below')])))
        self.assertEqual(rooms['k:1']['climb']['rise'], 4.6)
        rooms, report = plan(*pair())
        self.assertEqual(rooms['k:1']['climb']['rise'], rc.RISE_LEAST)
        rooms, _ = plan(*pair(reading(rises=[('up', '=', 'context', 'near:x')])))
        self.assertEqual(rooms['k:1']['climb']['rise'], rc.RISE_LEAST)

    def test_the_kind_only_from_a_quoted_way(self):
        told = {'up': {'kind': ['stairs', 'stated', 'worn steps lead up']}}
        self.assertEqual(plan(*pair(reading(exits=told)))[0]['k:1']['climb']['kind'], 'stairs')
        told = {'down': {'kind': ['scramble', 'implied', 'a rough way down']}}
        self.assertEqual(plan(*pair(None, reading(exits=told)))[0]['k:1']['climb']['kind'], 'path')
        told = {'up': {'kind': ['slope', 'stated', 'the ground slopes up']}}
        self.assertEqual(plan(*pair(reading(exits=told)))[0]['k:1']['climb']['kind'], 'bank')
        context = {'up': {'kind': ['slope', 'context', 'exit:up']}}
        self.assertNotIn('kind', plan(*pair(reading(exits=context)))[0]['k:1']['climb'])

    def test_rooms_not_in_the_open_are_left_out(self):
        cases = [
            (pair(lower_terrain='INDOORS'), 'INDOORS'),
            (pair(upper_terrain='CAVERN'), 'CAVERN'),
            (pair(upper_terrain='WATER'), 'water'),
            (pair(lower_terrain='CITY'), 'town'),
            (pair(reading(sky='roofed')), 'open sky'),
            (pair(None, reading(up_a_tree=[True, 'stated', 'high in the oak'])), 'tree'),
            (pair(None, reading(storey=[1, 'stated', 'the upper floor'])), 'storey'),
            (pair(reading(landform=['built', 'stated', 'a stone terrace'])), 'built'),
            (pair(lower_load=['DEATHTRAP']), 'deathtrap'),
        ]
        for case, why in cases:
            rooms, report = plan(*case)
            self.assertEqual(rooms, {}, why)
            self.assertTrue(any(why in reason for reason in report['left out']), (why, report['left out']))

    def test_a_shipped_sky_wins_over_the_reading(self):
        rooms, report = plan(*pair(), said={'k:2': {'sky': 'underground'}})
        self.assertEqual(rooms, {})
        rooms, _ = plan(*pair(reading(sky='roofed')), said={'k:1': {'sky': 'open'}})
        self.assertIn('k:1', rooms)

    def test_the_grid_decides_which_pairs_a_ledge_can_draw(self):
        self.assertIn('not side by side', list(plan(*pair(upper_at=(2, 0, 0)))[1]['left out'])[0])
        self.assertIn('not on one level', list(plan(*pair(upper_at=(1, 0, 1)))[1]['left out'])[0])
        joined = pair(lower_exs={'u': [2], 'e': [2]})
        self.assertIn('joined along the ground', list(plan(*joined)[1]['left out'])[0])

    def test_a_ladder_and_a_climb_of_another_layer_are_left_alone(self):
        ladder = {'up': {'kind': ['ladder', 'stated', 'a rope ladder hangs']}}
        rooms, report = plan(*pair(reading(exits=ladder)))
        self.assertEqual(rooms, {})
        self.assertIn('ladder', list(report['left out'])[0])
        rooms, report = plan(*pair(), climbs={'k:1': 'layout_hand.json'})
        self.assertEqual(rooms, {})
        self.assertIn('layout_hand.json', list(report['left out'])[0])
        rooms, _ = plan(*pair(), said={'k:2': {'ways': {'down': 'ladder'}}})
        self.assertEqual(rooms, {})

    def test_a_stale_or_missing_reading_writes_nothing(self):
        mm, keys, readings = pair()
        del readings['k:2']
        self.assertEqual(plan(mm, keys, readings)[0], {})
        mm, keys, readings = pair()
        rooms, report = rc.plan(mm, keys, readings, {}, {}, current=lambda i, r: i != 2)
        self.assertEqual(rooms, {})
        self.assertIn('reading not current', report['left out'])


class Shipped(unittest.TestCase):
    def setUp(self):
        with open(LAYER, encoding='utf-8') as handle:
            self.layer = json.load(handle)

    def test_every_line_is_a_valid_reading_climb(self):
        rooms = self.layer['rooms']
        self.assertGreater(len(rooms), 0)
        for key, entry in rooms.items():
            self.assertEqual(list(entry), ['climb'], key)
            climb = entry['climb']
            self.assertLessEqual(set(climb), {'rise', 'kind', 'origin', 'evidence'}, key)
            self.assertEqual(climb['origin'], 'reading', key)
            self.assertTrue(CLIMB_RISE[0] <= climb['rise'] <= CLIMB_RISE[1], key)
            self.assertGreaterEqual(climb['rise'], rc.RISE_LEAST, key)
            if 'kind' in climb:
                self.assertIn(climb['kind'], CLIMB_KINDS, key)
            self.assertTrue(climb['evidence'].startswith(rc.NOTE), key)

    def test_no_room_another_shipped_layer_climbs(self):
        _, climbs = rc.stated(rc.shipped_layers())
        self.assertEqual(set(self.layer['rooms']) & set(climbs), set())

    def test_the_pairs_the_user_named(self):
        # FIX.125: 7051 Edge of the Moors under 7027 Bruinen River Bluff, 6464 On a Bending Trail under 6465 A Sloping
        # Trail (XML ids of adra.xml), by their MUME ids.
        rooms = self.layer['rooms']
        self.assertIn('mume:11905169', rooms)
        self.assertIn('mume:13887052', rooms)
        self.assertEqual(rooms['mume:13887052']['climb'].get('kind'), 'path')
        self.assertNotIn('mume:14434596', rooms)
        self.assertNotIn('mume:5930818', rooms)


if __name__ == '__main__':
    unittest.main()
