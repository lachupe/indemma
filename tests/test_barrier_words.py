"""tools/barrier_words.py (FEAT.91 package 16): each barrier sentence of a room's words per side it names -> a kind.

The rule on the sentences of docs/tasks/natural-separators/BARRIER-WORDS.md and MAPEDIT.9's boulder slope (15161, "a steep
slope covered by fallen boulders blocks your way south" is south = rock slope); with the map, the shipped table
data/sides/barrier_words.json is what the tool builds.
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.planes import barrier_words as bw  # noqa: E402

ALL = ['n', 'e', 's', 'w']


def read(text, closed=ALL, terrain='FOREST'):
    sides, _census, _odd = bw.barrier_sides(text, closed, terrain)
    return {d: e['kind'] for d, e in sides.items()}


class Sentences(unittest.TestCase):
    def test_boulder_slope_mapedit_9(self):
        text = ('You can travel along a mountain pass north or west, but a steep slope covered by fallen boulders blocks '
                'your way south.')
        self.assertEqual(read(text, terrain='MOUNTAINS'), {'s': 'rock_slope'})

    def test_the_documents_examples(self):
        cases = [
            ('A nearly continuous wall of trees and greenery blocks your way north and east.', {'n': 'growth', 'e': 'growth'}),
            ('Giant boulders tower over you blocking your passage to the south.', {'s': 'rock'}),
            ('To the east, you can see beyond some valleys, but unfortunately the passage there is blocked off by '
             'overgrown bushes.', {'e': 'growth'}),
            ('The river lies to the west, but to the east a sandstone rock cliff prevents movement in that direction, '
             'although it gets lower to the south where it ends.', {'e': 'cliff'}),
            ('To the north, a cliff prevents you from leaving the water, while to the south you see a high tower.',
             {'n': 'cliff'}),
            ('To the north, a large gorge is blocking your way, making travel there impossible, while to the east you '
             'are happy to see an old house.', {'n': 'chasm'}),
            ("You can't go east because fallen trees and wildly sprawling, thorny bushes block your way.", {'e': 'thorns'}),
            ('The way east is blocked by impassable mounds of dead vegetation and fallen trees.', {'e': 'growth'}),
            ('A high hedge to the east prevents you from going in that direction.', {'e': 'hedge'}),
            ('West of here a tangled web of shrubs blocks the way.', {'w': 'growth'}),
            ('An old, dilapidated wooden fence runs east and west here and blocks the way to the north.', {'n': 'fence'}),
        ]
        for text, want in cases:
            self.assertEqual(read(text), want, text)

    def test_bank_by_its_words(self):
        self.assertEqual(read('A steep hillside completely blocks your way to the north.', terrain='HILLS'), {'n': 'bank'})
        self.assertEqual(read('A steep and rocky hillside rises up to the east, blocking further exploration.'),
                         {'e': 'rock_slope'})

    def test_every_side_and_except(self):
        text = ('The snow-capped peaks of the Blue Mountains surround you on all sides, except to the north, where a '
                'small path leads.')
        self.assertEqual(read(text), {'e': 'mountain', 's': 'mountain', 'w': 'mountain'})
        # "both sides" are the sides without a way through (the path's own ways are open)
        text = 'On both sides, huge trees and tangled weeds flank the path, and prevent you from leaving it.'
        self.assertEqual(read(text, closed=['e', 'w']), {'e': 'growth', 'w': 'growth'})

    def test_not_a_barrier(self):
        for text in ('Bushes and trees stand at intervals between it and you, but do not block out the view of the '
                     'gently flowing water.',
                     'The canopy of leaves blocks most of the sunlight to the north.',
                     'You cannot be sure, but you think you see glowing eyes to the west.',
                     'To the distant east, you see unpassable grasslands.'):
            self.assertEqual(read(text), {}, text)

    def test_height_and_density(self):
        sides, _, _ = bw.barrier_sides('A high hedge to the east prevents you from going in that direction.', ALL)
        self.assertEqual(sides['e'].get('height'), 'high')
        sides, _, _ = bw.barrier_sides('West of here a tangled web of shrubs blocks the way.', ALL)
        self.assertTrue(sides['w'].get('dense'))


def _default_map():
    from bake import world_bake  # noqa: E402
    return world_bake.default_map()


MAP = _default_map()


@unittest.skipUnless(os.path.exists(MAP), 'no map at %s' % MAP)
class OnTheMap(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.built, cls.report = bw.build(MAP)
        with open(bw.TABLE, encoding='utf-8') as f:
            cls.shipped = json.load(f)['rooms']

    def test_the_shipped_table_is_what_the_tool_builds(self):
        self.assertEqual(json.loads(json.dumps(self.built)) == self.shipped, True,
                         'data/sides/barrier_words.json is not what tools/barrier_words.py builds; run the tool again')

    def test_redhorn_boulder_slope(self):
        entry = self.built['mume:6842039']['south']   # MMapper 15161, The Redhorn Pass (MAPEDIT.9)
        self.assertEqual(entry['kind'], 'rock_slope')
        self.assertIn('fallen boulders', entry['evidence'])

    def test_every_entry_has_a_kind_and_evidence(self):
        for key, sides in self.built.items():
            for side, entry in sides.items():
                self.assertIn(side, ('north', 'east', 'south', 'west'), key)
                self.assertIn(entry['kind'], bw.KIND_ORDER, key)
                self.assertTrue(entry['evidence'], key)


if __name__ == '__main__':
    unittest.main()
