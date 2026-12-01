"""tools/place_culture.py: the rules of a place's culture on a tiny fixture (not the map's state)."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tools'))
import place_culture as pc  # noqa: E402


def run(own, built, wild, ways, spaces, cultures=pc.CULTURES):
    return pc.plan(own, set(built), set(wild), ways, spaces, cultures=cultures)


class Walker(unittest.TestCase):
    def test_space_marks_its_unread_rooms_but_not_wild_or_other_readings(self):
        rooms, report = run({1: 'numenorean', 4: 'mannish'}, [1, 2, 3, 4], [3], {}, {'space:town': {1, 2, 3, 4}})
        self.assertEqual(set(rooms), {2})
        self.assertEqual(rooms[2][0], 'numenorean')
        self.assertIn('1 of 4 rooms read numenorean', rooms[2][1])

    def test_outnumbered_is_no_place_and_a_tie_with_another_culture_is_one(self):
        rooms, _ = run({1: 'numenorean', 2: 'mannish', 3: 'mannish'}, [1, 2, 3, 4], [], {}, {'s': {1, 2, 3, 4}})
        self.assertEqual(rooms, {})
        rooms, _ = run({1: 'numenorean', 2: 'elven'}, [1, 2, 3], [], {}, {'s': {1, 2, 3}})
        self.assertEqual(set(rooms), {3})
        # a tie between two of the cultures written is no place
        rooms, _ = run({1: 'numenorean', 2: 'elven'}, [1, 2, 3], [], {}, {'s': {1, 2, 3}}, ('numenorean', 'elven'))
        self.assertEqual(rooms, {})

    def test_run_walks_built_rooms_and_stops_at_everything_else(self):
        ways = {1: [2], 2: [1, 3], 3: [2, 4], 4: [3, 5], 5: [4]}
        # 3 is a field that reads the culture itself: the run stops there; 4, 5 are a second run with no reading.
        rooms, report = run({1: 'numenorean', 3: 'numenorean'}, [1, 2, 4, 5], [3], ways, {})
        self.assertEqual(set(rooms), {2})
        self.assertEqual(len(report['places']), 1)

    def test_run_skips_rooms_a_space_holds(self):
        ways = {1: [2], 2: [1, 3], 3: [2]}
        rooms, _ = run({1: 'numenorean'}, [1, 2, 3], [], ways, {'s': {3}})
        self.assertEqual(set(rooms), {2})

    def test_rooms_two_cultures_claim_are_left_out(self):
        rooms, report = run({1: 'numenorean', 2: 'elven'}, [1, 2, 3], [], {}, {'a': {1, 3}, 'b': {2, 3}}, ('numenorean', 'elven'))
        self.assertEqual(rooms, {})
        self.assertEqual(report['conflicts'], 1)

    def test_merged_spaces(self):
        index = {'mume:%d' % i: i for i in range(1, 8)}
        found = {'a': {'rooms': ['mume:1', 'mume:2']}, 'b': {'rooms': ['mume:5']}}
        hand = {'a': {'add': ['mume:3'], 'remove': ['mume:1']}, 'b': {'state': 'rejected'}, 'c': {'members': ['mume:6']}}
        self.assertEqual(pc.merged_spaces(found, hand, index), {'a': {2, 3}, 'c': {6}})


class Keys(unittest.TestCase):
    def test_the_layer_is_keyed_by_overlay_key_not_by_map_id(self):
        out = pc.layer_of({5: ('numenorean', 'why')}, {7: {'culture': 'dwarven'}}, {5: 'fp:abc', 7: 'mume:119'})
        self.assertEqual(sorted(out), ['fp:abc', 'mume:119'])
        self.assertEqual(out['fp:abc']['culture'], 'numenorean')


class Builders(unittest.TestCase):
    """A reading's own builder (the user, 2026-11-12): strong rows are written, weak ones stay plain and are listed."""

    def test_stated_and_implied_are_strong_a_guess_is_not(self):
        self.assertTrue(pc.judge('dwarven', 'stated', '', '')[0])
        self.assertTrue(pc.judge('mannish', 'implied', '', '')[0])
        strong, why = pc.judge('mannish', 'guess', 'a shed by the road', '')
        self.assertFalse(strong)
        self.assertIn('guess', why)
        self.assertFalse(pc.judge('dwarven', 'lore', 'a tunnel', '')[0])

    def test_the_rooms_own_words_or_its_place_make_a_guess_strong(self):
        self.assertTrue(pc.judge('dwarven', 'guess', 'a hall the dwarves dug', '')[0])
        self.assertFalse(pc.judge('dwarven', 'guess', 'a hall the elves left', '')[0])
        self.assertTrue(pc.judge('elven', 'context', 'a hall', 'elven')[0])
        self.assertFalse(pc.judge('elven', 'context', 'a hall', 'dwarven')[0])

    def test_classify_keeps_every_row_in_one_list(self):
        mm = {i: {'terrain': t, 'name': n, 'desc': '', 'contents': ''} for i, (t, n) in {
            1: ('INDOORS', 'Hall'), 2: ('INDOORS', 'Shed'), 3: ('FIELD', 'Field'), 4: ('INDOORS', 'Burrow'), 5: ('INDOORS', 'Lair')}.items()}
        reads = {1: ('dwarven', 'dwarven', 'stated', 'q', None), 2: ('mannish', 'mannish', 'guess', '', None),
                 3: ('mannish', 'mannish', 'stated', 'q', None), 4: ('hobbit', 'hobbit', 'stated', 'q', None),
                 5: ('elven', 'elven', 'stated', 'q', None)}
        strong, weak, other = pc.classify(reads, {5: 'elven'}, mm, {}, set(), {})
        self.assertEqual((set(strong), set(weak), set(other)), ({1}, {2}, {3, 4}))
        self.assertEqual(len(strong) + len(weak) + len(other) + 1, len(reads))

    def test_a_ruined_room_carries_its_state_into_its_materials(self):
        entry = pc.materials_entry({'walls': 'dressed_stone', 'how': {'walls': 'stated'}}, 'dwarven', 'implied', 'q', ('ruined', 'stated'), 'basis implied')
        self.assertEqual((entry['culture'], entry['state'], entry['walls']), ('dwarven', 'ruined', 'dressed_stone'))
        self.assertEqual((entry['how']['culture'], entry['how']['state']), ('implied', 'stated'))
        kept = pc.materials_entry({'state': 'worn'}, 'mannish', 'guess', '', ('ruined', 'stated'), 'its place reads mannish')
        self.assertEqual((kept['state'], kept['how']['culture']), ('worn', 'building'))


if __name__ == '__main__':
    unittest.main()
