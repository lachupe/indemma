"""The hand's horns (FEAT.227 Ridges A, bake/land/horns.py): every row of data/overlays/land_hand.json `horns` keeps the horn's rules (one
summit, at least three aretes on distinct bearings falling from it, a flat seat only small and at the summit), and the rules themselves catch the broken shapes on made-up rows."""
import copy
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.land import horns
from bake.inputs import hand_layers  # noqa: E402
from bake.shared import hand_layer_files  # noqa: E402

PROV = {'reason': 'test', 'author': 'test', 'made': '2026-11-12'}


def arete(name, toward, end):
    return {'name': name, 'toward': toward, 'points': [[0.0, 0.0, 100.0], [end[0] / 2, end[1] / 2, 80.0], [end[0], end[1], None]],
            'ends_on': 7, 'why': 'test'}


HORN = dict(PROV, id='LH.H9', at=[0.0, 0.0], height=100.0, reach=3.0,
            aretes=[arete('E', 0.0, (4.0, 0.0)), arete('N', 90.0, (0.0, 4.0)), arete('SW', 225.0, (-3.0, -3.0))],
            seat={'at': [0.0, 0.0], 'radius': 0.5, 'height': 100.0, 'rooms': [1], 'why': 'test'}, checks=[{'kind': 'one_summit'}])


class Shipped(unittest.TestCase):
    def test_every_horn_keeps_the_rules(self):
        land = hand_layers.read(hand_layer_files.path_of('land'))
        rows = horns.read_hand_horns(hand_layer_files.path_of('land'))
        self.assertEqual(len(rows), len(land.get('horns') or []), 'a horn without reason, author or date')
        for row in rows:
            self.assertEqual(horns.faults(row), [], row['id'])


class Rules(unittest.TestCase):
    def broken(self, change):
        horn = copy.deepcopy(HORN)
        change(horn)
        return horns.faults(horn)

    def test_the_made_up_horn_is_whole(self):
        self.assertEqual(horns.faults(HORN), [])

    def test_two_aretes_are_too_few(self):
        self.assertTrue(self.broken(lambda h: h['aretes'].pop()))

    def test_an_arete_never_rises(self):
        self.assertTrue(self.broken(lambda h: h['aretes'][0]['points'][1].__setitem__(2, 120.0)))

    def test_an_arete_starts_at_the_summit(self):
        self.assertTrue(self.broken(lambda h: h['aretes'][0]['points'][0].__setitem__(0, 0.5)))

    def test_toward_is_the_first_leg(self):
        self.assertTrue(self.broken(lambda h: h['aretes'][0].__setitem__('toward', 40.0)))

    def test_two_aretes_on_one_bearing_are_one_edge(self):
        self.assertTrue(self.broken(lambda h: h['aretes'].append(arete('ENE', 20.0, (4.0, 1.46)))))

    def test_a_floor_end_names_its_room(self):
        self.assertTrue(self.broken(lambda h: h['aretes'][0].__setitem__('ends_on', None)))

    def test_a_seat_is_small_and_at_the_summit(self):
        self.assertTrue(self.broken(lambda h: h['seat'].__setitem__('radius', 2.0)))
        self.assertTrue(self.broken(lambda h: h['seat'].__setitem__('height', 90.0)))

    def test_an_unknown_check_is_refused(self):
        self.assertTrue(self.broken(lambda h: h['checks'].append({'kind': 'looks_nice'})))


if __name__ == '__main__':
    unittest.main()
