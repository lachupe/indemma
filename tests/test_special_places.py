"""tools/special_places.py (FEAT.29 phase 1) on a made-up map built from known rooms' texts: Moria's Watch-post is
low, the Graven Throne a landmark with described walls, Dol Guldur's huge cavern vast, a "Vast Cavern" of three
joined rooms one group whose dragon makes it a smob lair, the Vast Plains not vast, and a hand reading that
rejects a class is kept only while the room's text hash is current."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))  # the project, for the package bake
import special_places as sp  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402

WATCH_POST = ("This tiny room has a very low ceiling, so low that you must crouch down in order to squeeze in here. "
              "There is a very small hole at waist-level in the south wall, and you can observe a section of Durin's "
              "Way through it.")
THRONE = ("The walls are carved from the purest marble, illuminating the chamber and the columns that support the "
          "high, vaulted ceiling. The arches far above you are crafted from fine jade, and the engravings on them "
          "depict Durin's ancestors. Here sits a mighty throne.")
CAVERN = ("Tunnels open into this huge cavern from the north and the west. The walls are almost entirely vertical "
          "and naturally carved out of grey, columnar stone. They disappear into the impenetrable darkness above.")
LAIR = ("This seems to be the source of the heat, and the fog, and the muck which fouls these caves. Here, safe from "
        "daylight and stinging swords, some great beast has made its lair.")
PLAINS = "The vast plains stretch away to the horizon, the grass waving in the wind."


def room(name, desc, terrain='CAVERN', contents='', exits=None, area='Moria'):
    exits = exits or {}
    return dict(name=name, desc=desc, contents=contents, note='', area=area, server='', terrain=terrain,
                at=[0, 0, 0], mob=[], load=[], flags={}, exs={d: [t] for d, t in exits.items()},
                xf={d: set() for d in exits}, door={}, dflags={})


def made_up_map():
    return {
        1: room('Watch-post', WATCH_POST),
        2: room('The Graven Throne', THRONE, 'INDOORS'),
        3: room('Vast Dark Cavern', CAVERN, area='Dol Guldur'),
        4: room('Vast Cavern', 'A steaming, fetid cave.', exits={'e': 5}, area='the Misty Mountains'),
        5: room('Vast Cavern', LAIR, contents='Mithnaur the Dragon is sleeping here.\n', exits={'w': 4, 'e': 6},
                area='the Misty Mountains'),
        6: room('Vast Cavern', 'The cave goes on into the dark.', exits={'w': 5}, area='the Misty Mountains'),
        7: room('Vast Plains', PLAINS, 'FIELD', area='Rohan'),
        8: room('A Dusty Corridor', 'A plain corridor.', 'TUNNEL'),
    }


def run(mm, read=None):
    keys = {i: 'mume:%d' % i for i in mm}
    return {x['id']: x for x in sp.census(mm, keys, {}, read or {}, {})}


class ScorerTest(unittest.TestCase):
    def setUp(self):
        self.mm = made_up_map()
        self.out = run(self.mm)

    def test_low_ceiling(self):
        self.assertIn('height', self.out[1]['classes'])
        self.assertTrue(any('low' in e for e in self.out[1]['evidence']['height']))

    def test_throne_is_a_landmark_with_walls(self):
        self.assertIn('landmark', self.out[2]['classes'])
        self.assertIn('walls', self.out[2]['classes'])
        self.assertIn('height', self.out[2]['classes'])

    def test_huge_cavern_lost_in_darkness_is_vast(self):
        self.assertIn('vast', self.out[3]['classes'])
        self.assertIsNone(self.out[3]['group'])

    def test_vast_cavern_is_one_group_of_three_with_a_smob(self):
        for i in (4, 5, 6):
            self.assertIn('vast', self.out[i]['classes'], i)
            self.assertEqual(self.out[i]['group']['rooms'], 3)
        self.assertIn('smob', self.out[5]['classes'])
        self.assertEqual(self.out[5]['smobs'], ['mithnaur the dragon'])
        places = sp.by_class(list(self.out.values()), 'vast')
        self.assertEqual(sum(1 for x in places if x['name'] == 'Vast Cavern'), 1)

    def test_vast_plains_are_not_a_vast_space(self):
        self.assertNotIn('vast', self.out.get(7, {}).get('classes', {}))

    def test_plain_corridor_is_not_listed(self):
        self.assertNotIn(8, self.out)

    def test_fighting_line_places_the_player_not_the_boss(self):
        found = sp.smob_scores('Radikas the Dwarf is here, fighting Unqalome the Great Dark.\n')
        self.assertEqual(found[0][2], 1.0)
        found = sp.smob_scores('The corpse of the kraken is lying here.\n')
        self.assertEqual(found[0][2], 2.5)


class UserTest(unittest.TestCase):
    """The user's answers of 2026-10-14: legend homes are skipped, the lairs named by room are lairs, the tall orc is
    no smob."""

    def test_legend_homes_are_skipped(self):
        home = room("Diane's Room", 'Tapestries hang from the carved walls, painted with murals.', 'INDOORS')
        named = room("Risneth's Chamber", 'Carved trim and painted walls.', 'INDOORS')
        named['server'] = '1234'
        hall = room("Durin's Hall", 'Carved pillars and murals of runes line this great hall.', 'INDOORS')
        guard = room("Guard's Quarters", 'Banners and carved shields hang on the walls.', 'INDOORS')
        self.assertTrue(sp.legend_home(home))
        self.assertTrue(sp.legend_home(named))
        self.assertFalse(sp.legend_home(hall))
        self.assertFalse(sp.legend_home(guard))
        out = run({1: home, 2: hall})
        self.assertNotIn(1, out)
        self.assertIn(2, out)

    def test_user_lair_by_room(self):
        mm = {1: room('The Graven Throne', THRONE, 'INDOORS')}
        out = run(mm)
        self.assertIn('smob', out[1]['classes'])
        self.assertEqual(out[1]['smobs'], ['balrog'])
        self.assertTrue(sp.confirmed(dict(out[1], read={'reject': ['smob']}), 'smob'))

    def test_tall_orc_is_no_smob(self):
        self.assertEqual(sp.smob_scores('A tall orc of the White Hand glares through squinted eyes.\n'), [])


class ReadingTest(unittest.TestCase):
    def test_reading_rejects_while_current(self):
        mm = made_up_map()
        h = rr.text_hash(mm, 2)
        read = {'mume:2': {'key': 'mume:2', 'text_hash': h, 'classes': ['landmark', 'walls'], 'reject': ['height'],
                           'vision': 'black-walled hall, a gem-studded stone throne'}}
        out = run(mm, read)
        self.assertEqual(out[2]['read']['vision'], 'black-walled hall, a gem-studded stone throne')
        self.assertFalse(sp.confirmed(out[2], 'height'))
        self.assertTrue(sp.confirmed(out[2], 'landmark'))
        read['mume:2']['text_hash'] = 'stale'
        self.assertNotIn('read', run(mm, read)[2])

    def test_briefs_markdown(self):
        brief = {'key': 'mume:5', 'name': 'Vast Cavern', 'area': 'the Misty Mountains', 'scale': 'vast',
                 'preset': 'cavern', 'rooms': [4, 5, 6], 'spirit': 'A dragon sleeps in the hot dark.',
                 'size': {'words': 'enormous', 'guess_m': [60, 60]},
                 'ceiling': {'seen': False, 'height': 'not stated', 'quote': 'beyond the limits of your sight'},
                 'edges': 'darkness', 'floor': 'slime', 'light': [{'source': 'red glow', 'where': 'south-east',
                                                                    'quote': 'flickering hot red light'}],
                 'dressing': [], 'approaches': [], 'must_not': 'no sunlight'}
        md = sp.briefs_markdown([brief])
        self.assertIn('## Vast: cavern (1)', md)
        self.assertIn('### Vast Cavern (the Misty Mountains) `mume:5`, 3 rooms', md)
        self.assertIn('red glow, south-east ("flickering hot red light")', md)
        self.assertIn('out of sight', md)

    def test_markdown_has_every_class(self):
        out = run(made_up_map())
        md = sp.markdown(list(out.values()), {'map': {'file': 'made-up.xml', 'sha1': '0' * 40}})
        for title in sp.TITLES.values():
            self.assertIn('## ' + title, md)


    def test_places_treated_elsewhere_are_marked(self):
        # The user, 2026-10-16: FEAT.29 owns the list, hand tickets keep their places (ELSEWHERE).
        self.assertEqual(sp.elsewhere('mume:0', 37216, "Durin's Chimney", 'Moria'), 'MAPEDIT.22')
        self.assertEqual(sp.elsewhere('mume:8579357', 38236, 'The Foot of the Endless Stair', 'Moria'), 'MAPEDIT.17')
        self.assertEqual(sp.elsewhere('mume:0', 1, 'The Endless Stair', 'Moria'), 'MAPEDIT.17')
        self.assertEqual(sp.elsewhere('mume:0', 60199, 'Chasm Trail', 'Dunland'), 'FEAT.16')
        self.assertEqual(sp.elsewhere('mume:0', 1, 'A Dusty Hut', 'Dunland'), None)
        self.assertEqual(sp.elsewhere('mume:0', 1, 'The Tower of the North', 'Rivendell'), 'MAPEDIT.33')
        self.assertEqual(sp.elsewhere('mume:13206174', 8147, 'Vast Cavern', 'the Misty Mountains'), None)
        mm = made_up_map()
        mm[9] = room('Chasm Trail', 'A narrow trail winds down into a vast chasm; the gigantic void yawns below.',
                     'MOUNTAINS', area='Dunland')
        out = run(mm)
        self.assertEqual(out[9].get('elsewhere'), 'FEAT.16')
        self.assertNotIn('elsewhere', out[5])
        md = sp.markdown(list(out.values()), {'map': {'file': 'made-up.xml', 'sha1': '0' * 40}})
        self.assertIn('**treated elsewhere: FEAT.16**', md)
        self.assertIn('## Treated elsewhere', md)
        self.assertIn('## Proposed next', md)


if __name__ == '__main__':
    unittest.main()
