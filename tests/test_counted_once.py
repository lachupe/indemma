"""One thing named twice counts once, and things the words say were pulled down are not drawn (FIX.2053), on made-up rooms.

    python3 -m unittest tests.test_counted_once
"""
import unittest

from tests.test_props_bake import bake, prop


def numbers(entry):
    return {item['prop'].split('@')[0].split(':')[0]: item.get('n', 1) for item in entry['baked_props']}


def two(kind, first, second, desc, contents='', **more):
    entry, _, _ = bake(props=[prop(kind, first, **more), prop(kind, second)], desc=desc, room={'contents': contents})
    return numbers(entry)[kind]


class CountedOnce(unittest.TestCase):
    def test_a_head_lying_by_the_statues_is_no_further_statue(self):
        desc = 'Two statues frame the arch. Their heads were smashed, and here you find one of the heads, badly battered.'
        self.assertEqual(two('statue', 'Two statues frame the arch', 'one of the heads, badly battered', desc, n=2), 2)

    def test_a_dragonhead_on_the_wall_is_no_further_statue(self):
        desc = 'A statue of stone stands here. On the wall a huge dragonhead protrudes.'
        self.assertEqual(two('statue', 'A statue of stone stands', 'a huge dragonhead protrudes', desc), 1)

    def test_heads_named_before_the_statue_give_it_no_number(self):
        desc = 'Two heads lie on the floor beneath a statue of stone.'
        self.assertEqual(two('statue', 'Two heads lie', 'a statue of stone', desc, n=2), 1)

    def test_two_statues_named_after_a_head_stay_two(self):
        desc = 'A head lies here. A statue of a king stands here. A statue of a queen stands there.'
        entry, _, _ = bake(props=[prop('statue', 'A head lies'), prop('statue', 'A statue of a king'),
                                  prop('statue', 'A statue of a queen')], desc=desc)
        self.assertEqual(numbers(entry)['statue'], 2)

    def test_two_statues_stay_two(self):
        desc = 'A statue of a bear stands here. A statue of a ranger with a carved head of an elk stands there.'
        self.assertEqual(two('statue', 'A statue of a bear', 'A statue of a ranger with a carved head of an elk', desc), 2)

    def test_the_bare_mention_of_the_thing_on_the_ground_is_that_thing(self):
        self.assertEqual(two('bench', 'A crumbling stone bench leans', 'An old bench, grass and weeds',
                             'An old bench, grass and weeds fill the hut.', 'A crumbling stone bench leans into the earth here.'), 1)

    def test_a_mention_told_apart_is_another_thing(self):
        self.assertEqual(two('table', 'A small oaken table has been set here', 'a large table here',
                             'There is a large table here.', 'A small oaken table has been set here.'), 2)
        self.assertEqual(two('bench', 'A stone bench is here', 'another bench stands by the door',
                             'another bench stands by the door.', 'A stone bench is here.'), 2)


class PulledDown(unittest.TestCase):
    DESC = ('Niches are cut into the wall; judging from the fragments scattered about, the statues that once filled these niches '
            'have all been pulled down and demolished.')

    def test_statues_the_words_say_were_pulled_down_are_not_drawn(self):
        entry, _, _ = bake(props=[prop('statue', 'Niches are cut into the wall', what='niches with pulled-down statues', n=24)],
                           desc=self.DESC)
        self.assertNotIn('statue', numbers(entry))

    def test_a_thing_of_another_name_is_not_taken_by_a_denial_elsewhere(self):
        entry, _, _ = bake(props=[prop('bush', 'Some delicious wild strawberries grow', what='wild strawberries')],
                           desc='Some delicious wild strawberries grow here. No bushes offer a handhold.')
        self.assertIn('bush', numbers(entry))

    def test_a_partial_removal_takes_nothing_away(self):
        entry, _, _ = bake(props=[prop('rubble', 'Rubble lies here', what='rubble')],
                           desc='Rubble lies here, though some of the rubble has been removed.')
        self.assertIn('rubble', numbers(entry))

    def test_a_statue_still_standing_beside_the_fallen_ones_stays(self):
        entry, _, _ = bake(props=[prop('statue', 'A single statue stands', n=1)],
                           desc=self.DESC + ' A single statue stands by the door.')
        self.assertIn('statue', numbers(entry))


if __name__ == '__main__':
    unittest.main()
