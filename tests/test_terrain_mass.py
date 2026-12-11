"""tools/side_facts.py terrain_facts() (FEAT.91 package 10): the rock barrier masses, as a rule on a made-up map and side table.

A closed rock side (package 17's table: rock, mountain, cliff, rock_slope) of a room of the hills or the mountains with no room
across gets an "up" fact of source "terrain", the weakest: its height by the kind (mountains 6-10, a hill room's 0.8 of it, a
boulder slope 3.5-5 at 50 degrees); no fact where a room stands across, a way leads through, the words already hold the side,
the kind is not rock (a bank, growth) or the room is not of the hills or the mountains. merge_terrain() never replaces a fact.
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.side_plan import side_facts as sf  # noqa: E402


def room(terrain, at, exs=None):
    return {'terrain': terrain, 'at': at, 'exs': exs or {}, 'xf': {}}


class TerrainMass(unittest.TestCase):
    def setUp(self):
        # 1 mountains at (0,0): north free, east a room across (2), south a way out (to 3), west free but a bank
        # 4 hills at (5,5): every side free; 6 forest at (9,9)
        self.mm = {1: room('MOUNTAINS', (0, 0, 0), {'s': [3]}), 2: room('MOUNTAINS', (1, 0, 0)), 3: room('HILLS', (0, -1, 0)),
                   4: room('HILLS', (5, 5, 0)), 6: room('FOREST', (9, 9, 0))}
        self.table = {'k1': {'north': {'kind': 'mountain'}, 'east': {'kind': 'rock'}, 'south': {'kind': 'rock'},
                             'west': {'kind': 'bank'}},
                      'k4': {'north': {'kind': 'rock'}, 'east': {'kind': 'rock_slope'}, 'south': {'kind': 'cliff'},
                             'west': {'kind': 'rock'}},
                      'k6': {'north': {'kind': 'rock'}}}
        self.by_key = {'k1': 1, 'k4': 4, 'k6': 6}
        fd, self.path = tempfile.mkstemp(suffix='.json')
        with os.fdopen(fd, 'w') as fh:
            json.dump({'rooms': self.table}, fh)

    def tearDown(self):
        os.unlink(self.path)

    def facts(self, have=None):
        return sf.terrain_facts(None, have or {}, self.path, self.mm, self.by_key)[0]

    def test_free_rock_sides_only(self):
        got = self.facts()
        self.assertEqual(sorted(got['1']), ['n'])                 # e: a room across; s: a way; w: a bank
        self.assertEqual(sorted(got['4']), ['e', 'n', 's', 'w'])
        self.assertNotIn('6', got)                                # a forest's side is growth, never rock
        for by in got.values():
            for f in by.values():
                self.assertEqual((f['way'], f['source']), ('up', 'terrain'))

    def test_heights_by_kind(self):
        got = self.facts()
        self.assertTrue(6.0 <= got['1']['n']['height'] <= 10.0)
        self.assertTrue(4.0 * sf.TERRAIN_HILLS <= got['4']['n']['height'] <= 7.0 * sf.TERRAIN_HILLS)
        self.assertTrue(3.5 <= got['4']['e']['height'] <= 5.0)
        self.assertEqual(got['4']['e']['angle'], 50.0)
        self.assertEqual(got['4']['s']['kind'], 'cliff')
        self.assertEqual(got, self.facts())                       # seeded: the same every bake

    def test_words_win(self):
        words = {'4': {'n': {'way': 'down', 'height': 9.0, 'source': 'reading'}}}
        got = self.facts(words)
        self.assertNotIn('n', got['4'])
        sf.merge_terrain(words, got)
        self.assertEqual(words['4']['n']['source'], 'reading')
        self.assertEqual(words['4']['e']['source'], 'terrain')
        self.assertEqual(sf.SOURCE_RANK['terrain'], min(sf.SOURCE_RANK.values()))


if __name__ == '__main__':
    unittest.main()
