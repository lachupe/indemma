"""tools/readings_sides.py (TODO Y.2): the readings' blocked sides as the shipped layer data/overlays/readings_sides.json.

Synthetic rooms pin the mapping, the guard on a side with a way through it (either room's exit) and the precedence of a
hand layer's side, and a quoted rock row closing its side wherever it is (FEAT.226); the shipped layer is pinned on rooms by key (the walls
of Fornost as stone) and checked for what it may hold: the kinds drawn today, a note on every room, no stone from a
natural word. With the map, it must be what the tool builds from the shipped inputs.
"""
# reads: world
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.inputs import readings_sides as rs  # noqa: E402
from bake.shared import words as word_lists  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_sides.json')


def room(x, y, terrain='FIELD', exs=None, xf=None):
    return {'at': [x, y, 0], 'terrain': terrain, 'exs': exs or {}, 'xf': xf or {}}


def reading(*rows):
    return {'features': [['blocked'] + list(r) for r in rows]}


class Mapping(unittest.TestCase):
    def test_words(self):
        for by, kind in [('cliff', 'rock'), ('cliffs', 'rock'), ('rubble', 'rock'), ('steep_slope', 'hedge'),
                         ('thorns', 'hedge'), ('dense forest', 'hedge'), ('bushes', 'hedge'), ('fence', 'hedge'),
                         ('wall', 'stone'), ('palisade', 'hedge'), ('river', ''), ('ditch', '')]:
            self.assertEqual(rs.mapped(by)[0], kind, by)
        self.assertEqual(rs.mapped('cliff'), ('rock', 'cliff'))
        self.assertEqual(rs.mapped('brambles'), ('hedge', 'thorns'))
        self.assertEqual(rs.mapped('trees'), ('hedge', 'wood_edge'))
        self.assertEqual(rs.mapped('rubble'), ('rock', 'scree'))
        self.assertEqual(rs.mapped('bushes'), ('hedge', 'brush'))
        self.assertEqual(rs.mapped('fallen_trunks'), ('hedge', 'wood_edge'))
        self.assertEqual(rs.mapped('slope'), ('hedge', 'bank'))
        self.assertEqual(rs.mapped('river'), ('', 'water'))
        self.assertEqual(rs.mapped('wall', 'the crumbling remains of a wall'), ('stone', 'ruin_wall'))
        self.assertEqual(rs.mapped('ruins'), ('stone', 'ruin_wall'))
        # Every finer kind the map names is one OverlaySchema knows, with its coarse kind.
        for coarse, fine in rs.MAP.values():
            if fine and fine != 'water':
                self.assertEqual(rs.FINE_COARSE[fine], coarse, fine)

    def test_banks(self):
        # Slopes and banks of earth are the soft bank kind over hedge (the user, 2026-10-04); of rock, in the mountains,
        # a town or under rock, plain rock as before.
        for by, quote in [('slope', 'a steep slope to the east'), ('bank', 'The north bank is raised'),
                          ('steep_bank', 'too steep to scramble down'), ('incline', 'a sharp incline'),
                          ('hillside', 'Steep hillsides form tall walls'), ('embankment', 'a grassy embankment'),
                          ('escarpment', 'an escarpment of earth'), ('mound', 'blocked by a long mound')]:
            self.assertEqual(rs.mapped(by, quote, 'FIELD'), ('hedge', 'bank'), by)
        for by, quote, terrain in [('rock slope', 'climbs sharply', 'FIELD'), ('scree slope', 'loose', 'FIELD'),
                                   ('bank', 'Steep, debris-choked banks prevent any', 'WATER'),
                                   ('slope', 'the rocky slope', 'HILLS'), ('slope', 'too steep', 'MOUNTAINS'),
                                   ('slope', 'too steep', 'CITY'), ('slope', 'too steep', 'CAVERN')]:
            self.assertEqual(rs.mapped(by, quote, terrain), ('rock', ''), (by, terrain))
        # Hills and ridges are no bank: plain rock.
        self.assertEqual(rs.mapped('hills', 'rising hills'), ('rock', ''))
        self.assertEqual(rs.mapped('ridge', 'a ridge'), ('rock', ''))

    def test_height_and_along(self):
        self.assertEqual(rs.height_of('tall cliffs border the field'), 'high')
        self.assertEqual(rs.height_of('a waist-high fence'), 'low')
        self.assertEqual(rs.height_of('a low thicket'), 'low')
        self.assertEqual(rs.height_of('thorns block the way'), '')
        self.assertEqual(rs.along_of('a fence runs along the western half', 'north'), 'west half')
        self.assertEqual(rs.along_of('thorns fill the north-east corner', 'north'), 'east end')
        self.assertEqual(rs.along_of('the northern half', 'north'), '')
        self.assertEqual(rs.along_of('the southern end of the side', 'west'), 'south end')

    def test_natural_walls_are_rock(self):
        self.assertEqual(rs.mapped('wall', 'sheer rock walls prevent passage')[0], 'rock')
        self.assertEqual(rs.mapped('earthen wall', 'the valley dead-ends'), ('hedge', 'bank'))
        self.assertEqual(rs.mapped('earthen wall', 'the valley dead-ends', 'CAVERN'), ('rock', ''))
        self.assertEqual(rs.mapped('wall', 'slippery walls of the cavern')[0], 'rock')
        self.assertEqual(rs.mapped('wall', 'blocked by a wall', 'MOUNTAINS')[0], 'rock')
        self.assertEqual(rs.mapped('wall', 'A dry stone wall stands to the')[0], 'stone')
        self.assertEqual(rs.mapped('wall', 'A wall built from smoothed rocks')[0], 'stone')
        self.assertEqual(rs.mapped('wall', 'walls of Fornost dominate')[0], 'stone')
        self.assertEqual(rs.mapped('wall', 'stands a large wooden fence'), ('hedge', 'fence'))

    def test_walls_by_the_words(self):
        # review 2026-10-18 E14: 8077 On a River's stone walls are the gorge's rock; a single stone wall, a field's, is built
        river = 'On a River. Huge stone walls border the river both north and south, imprisoning it'
        self.assertEqual(rs.mapped('wall', 'Huge stone walls border the river', 'WATER', river)[0], 'rock')
        self.assertEqual(rs.mapped('wall', 'Huge stone walls border the river', 'CITY', river)[0], 'stone')
        self.assertEqual(rs.mapped('wall', 'Old stone walls prevent', 'FIELD', 'Abandoned Ranch. Old stone walls')[0], 'stone')
        self.assertEqual(rs.mapped('wall', 'A low stone wall prevents', 'FOREST', 'Grove. A low stone wall, the river')[0], 'stone')
        self.assertEqual(rs.mapped('wall', 'tall stone walls', 'FIELD', 'A Walled Animal Pen. tall stone walls, the river')[0], 'stone')

    def test_land_walls_fix302(self):
        # FIX.302: 15667's "A low, jagged wall" (beside 15679 Narrow Field), a gorge's wall over a plain, the walls of a basin a
        # cataclysm made in the mountains are rock; a field's ruined rock wall, a boarded-up tunnel wall, a town's stay built.
        basin = ('Basin at the Base of the Waterfall. The rock faces on the east and south cliffs are always slippery. '
                 'A low, jagged wall running from the eastern cliff blocks travel to the north.')
        self.assertEqual(rs.mapped('wall', 'A low, jagged wall', 'WATER', basin)[0], 'rock')
        plain = 'Rolling Plains. A large unscalable wall blocks access to the river, which flows beneath in a deep gorge.'
        self.assertEqual(rs.mapped('wall', 'A large unscalable wall', 'FIELD', plain)[0], 'rock')
        ridge = ('On a Blasted Ridge. Some sort of a natural cataclysm must have visited this section of the ridge. Progress has '
                 'been rendered quite impossible by the highly unstable, crumbling walls of this small basin.')
        self.assertEqual(rs.mapped('wall', 'highly unstable, crumbling walls', 'MOUNTAINS', ridge)[0], 'rock')
        meadow = ('Grassy Meadow. A low rock wall, ruined with the passage of time, blocks travel to the north. The wall appears '
                  'unstable, built from large grey rocks.')
        self.assertEqual(rs.mapped('wall', 'A low rock wall, ruined', 'FIELD', meadow)[0], 'stone')
        tunnel = 'Watery Junction. The wall to the east is now boarded up with old-looking wood.'
        self.assertEqual(rs.mapped('wall', 'now boarded up with', 'WATER', tunnel)[0], 'stone')
        alley = 'The Sharp Knife Alley. The high, grey city wall blocks the way, the rocks of the cliff behind it.'
        self.assertEqual(rs.mapped('wall', 'The high, grey city wall blocks', 'CITY', alley)[0], 'stone')


class Plan(unittest.TestCase):
    def setUp(self):
        # 1 at (0,0) with an exit east to 2; 3 north of 1 with an exit south into 1; 4 west of 1, no exits.
        self.mm = {1: room(0, 0, exs={'e': [2]}), 2: room(1, 0, exs={'w': [1]}),
                   3: room(0, 1, exs={'s': [1]}), 4: room(-1, 0), 5: room(5, 5, exs={'n': [6]}, xf={'n': {'NO_EXIT'}}),
                   6: room(9, 9)}
        self.keys = {i: 'k%d' % i for i in self.mm}

    def run_plan(self, readings, hand=None):
        return rs.plan(self.mm, self.keys, readings, hand or {})

    def test_exit_guard_both_ways(self):
        rooms, report = self.run_plan({'k1': reading(['east', 'cliff', 'stated', 'a cliff'],
                                                     ['north', 'cliff', 'stated', 'a cliff'],
                                                     ['south', 'cliff', 'stated', 'a cliff'])})
        # East: its own exit. North: room 3's exit south comes in through it. South: closed.
        self.assertEqual(rooms['k1']['boundaries'], {'south': 'rock'})
        self.assertEqual(report['rows']['a way through that side: not applied'], 2)

    def test_no_exit_flag_is_closed(self):
        rooms, _ = self.run_plan({'k5': reading(['north', 'thorns', 'stated', 'thorns block the way'])})
        self.assertEqual(rooms['k5']['boundaries'], {'north': 'hedge'})

    def test_hand_wins_here_and_across(self):
        hand = {'k1': {'south': ('stone', 'readings.json')}, 'k4': {'east': ('none', 'spaces.json')}}
        rooms, report = self.run_plan({'k1': reading(['south', 'cliff', 'stated', 'x'], ['west', 'cliff', 'stated', 'x'])},
                                      hand)
        self.assertNotIn('k1', rooms)
        self.assertEqual(report['rows']['a hand layer sets the side: the hand wins'], 2)

    def test_dropped_rows(self):
        rooms, report = self.run_plan({'k4': reading(['west', 'cliff', 'guess', 'x'], ['west', 'cliff', 'lore', 'x'],
                                                     ['northwest', 'cliff', 'stated', 'x'],
                                                     ['south', 'cliff', 'stated', 'a cliff rises far to the south'],
                                                     ['north', 'river', 'stated', 'the river'],
                                                     ['east', 'ditch', 'stated', 'a ditch'])})
        self.assertEqual(rooms, {})
        rows = report['rows']
        self.assertEqual(rows['not quoted (guess, lore, context): dropped'], 2)
        self.assertEqual(rows['diagonal or vertical side: counted only'], 1)
        self.assertEqual(rows['a view (far, distant, horizon): dropped'], 1)
        self.assertEqual(rows['water: the water bounds itself, not written'], 1)
        self.assertEqual(rows['word off the list: not written'], 1)

    def test_higher_kind_wins_and_provenance(self):
        rooms, report = self.run_plan({'k4': reading(['west', 'forest', 'stated', 'dense trees'],
                                                     ['west', 'wall', 'implied', 'an old stone wall'])})
        self.assertEqual(rooms['k4']['boundaries'], {'west': 'stone'})
        note = rooms['k4']['note']
        self.assertTrue(note.startswith('reading '), note)
        self.assertIn('"dense trees"', note)
        self.assertIn('(implied)', note)
        self.assertEqual(report['written sides whose words want a finer kind'], {'wood_edge': 1})
        # The finer kind goes with the coarse kind that won: a wood edge under a stone wall is not written.
        self.assertNotIn('side_kinds', rooms['k4'])

    def test_finer_kinds(self):
        rooms, report = self.run_plan({'k4': reading(['west', 'thorns', 'stated', 'a tall wall of thorns'],
                                                     ['west', 'bushes', 'stated', 'bushes'],
                                                     ['south', 'forest', 'stated', 'the forest'],
                                                     ['north', 'fence', 'stated', 'a waist-high fence along the western half'])})
        kinds = rooms['k4']['side_kinds']
        self.assertEqual(kinds['west']['kind'], 'thorns')           # thorns over brush on one side
        self.assertEqual(kinds['west']['height'], 'high')
        self.assertIn('"a tall wall of thorns"', kinds['west']['evidence'])
        self.assertEqual(kinds['south'], {'kind': 'wood_edge', 'evidence': 'forest (stated) "the forest"'})
        self.assertEqual(kinds['north']['kind'], 'fence')
        self.assertEqual(kinds['north']['height'], 'low')
        self.assertEqual(kinds['north']['along'], 'west half')
        self.assertEqual(rooms['k4']['boundaries'], {'west': 'hedge', 'south': 'hedge', 'north': 'hedge'})

    def test_no_finer_kind_under_rock_or_a_fence_in_town(self):
        self.mm[7] = room(20, 20, terrain='CAVERN')
        self.mm[8] = room(30, 30, terrain='CITY')
        self.keys.update({7: 'k7', 8: 'k8'})
        rooms, report = self.run_plan({'k7': reading(['west', 'rubble', 'stated', 'rubble']),
                                       'k8': reading(['west', 'fence', 'stated', 'a fence'])})
        self.assertEqual(rooms['k7']['boundaries'], {'west': 'rock'})
        self.assertNotIn('side_kinds', rooms['k7'])
        self.assertEqual(rooms['k8']['boundaries'], {'west': 'hedge'})
        self.assertNotIn('side_kinds', rooms['k8'])


class QuotedRock(unittest.TestCase):
    """FEAT.226: a quoted rock or cliff row closes its side wherever it is; the land follows the closed side
    (bake/land/landform_field.py), never the other way round (the 2026-10-03 flat-land veto is gone)."""

    def setUp(self):
        self.mm = {1: room(0, 0), 2: room(10, 0, terrain='HILLS'),
                   3: {'at': [20, 0, -1], 'terrain': 'FIELD', 'exs': {}, 'xf': {}}}
        self.keys = {i: 'k%d' % i for i in self.mm}

    def test_a_quoted_cliff_closes_on_open_ground(self):
        rows = [[s, 'cliff', 'stated', 'sheer cliffs'] for s in ('north', 'west', 'east', 'south')]
        rooms, _ = rs.plan(self.mm, self.keys, {'k1': reading(*rows)}, {})
        self.assertEqual(rooms['k1']['boundaries'], {s: 'rock' for s in ('north', 'west', 'east', 'south')})
        self.assertEqual({fine['kind'] for fine in rooms['k1']['side_kinds'].values()}, {'cliff'})
        self.assertEqual(rooms['k1']['side_kinds']['north']['height'], 'high')

    def test_a_cliff_is_never_made_a_crag_by_the_land(self):
        rooms, _ = rs.plan(self.mm, self.keys, {'k2': reading(['east', 'cliff', 'stated', 'x'])}, {})
        self.assertEqual(rooms['k2']['side_kinds']['east']['kind'], 'cliff')

    def test_crag_over_scree(self):
        rooms, _ = rs.plan(self.mm, self.keys, {'k2': reading(['east', 'crag', 'stated', 'low crags'],
                                                              ['east', 'rubble', 'stated', 'rubble'])}, {})
        self.assertEqual(rooms['k2']['boundaries'], {'east': 'rock'})
        self.assertEqual(rooms['k2']['side_kinds']['east']['kind'], 'cliff')      # cliff over scree, a crag word a cliff

    def test_bank_and_its_guards(self):
        # A slope is written as a bank over hedge; its height from the words. A bank under the surface, or in water with
        # nobody across, is plain rock (and under rock not written as a kind).
        self.mm[4] = room(30, 0, terrain='WATER')
        self.mm[5] = room(40, 0, terrain='WATER')
        self.mm[6] = room(41, 0)
        self.keys.update({4: 'k4', 5: 'k5', 6: 'k6'})
        rooms, report = rs.plan(self.mm, self.keys, {
            'k1': reading(['east', 'slope', 'stated', 'a steep slope to the east'],
                          ['south', 'bank', 'stated', 'the high bank to the south']),
            'k3': reading(['east', 'slope', 'stated', 'a slope']),
            'k4': reading(['east', 'bank', 'stated', 'the banks are too steep']),
            'k5': reading(['east', 'bank', 'stated', 'the banks are too steep'])}, {})
        self.assertEqual(rooms['k1']['boundaries'], {'east': 'hedge', 'south': 'hedge'})
        self.assertEqual(rooms['k1']['side_kinds']['east'], {'kind': 'bank', 'evidence': 'slope (stated) "a steep slope to the east"'})
        self.assertEqual(rooms['k1']['side_kinds']['south']['height'], 'high')
        self.assertEqual(rooms['k3']['boundaries'], {'east': 'rock'})
        self.assertNotIn('side_kinds', rooms['k3'])
        self.assertEqual(rooms['k4']['boundaries'], {'east': 'rock'})          # water, nobody across: plain rock
        self.assertEqual(rooms['k5']['side_kinds']['east']['kind'], 'bank')   # land across
        self.assertEqual(report['rows']['a bank under the surface or in water with no land across: plain rock'], 2)

    def test_bank_under_thorns_and_rock(self):
        rooms, _ = rs.plan(self.mm, self.keys, {'k1': reading(['east', 'slope', 'stated', 'a slope'],
                                                              ['east', 'thorns', 'stated', 'thorns'],
                                                              ['north', 'slope', 'stated', 'a slope'],
                                                              ['north', 'cliff', 'stated', 'cliffs'])}, {})
        self.assertEqual(rooms['k1']['side_kinds']['east']['kind'], 'thorns')
        self.assertEqual(rooms['k1']['boundaries']['north'], 'rock')
        self.assertEqual(rooms['k1']['side_kinds']['north']['kind'], 'cliff')

    def test_stone_is_not_the_lands_business(self):
        rooms, _ = rs.plan(self.mm, self.keys, {'k1': reading(['east', 'wall', 'stated', 'a dry stone wall'])}, {})
        self.assertEqual(rooms['k1']['boundaries'], {'east': 'stone'})


class SeaEdges(unittest.TestCase):
    """FIX.69(a), as the user corrected it on 2026-10-04 ("Shoreline rule is a mistake and only exceptions should be
    treated differently"): sea edges come only from the sea's hand list (data/overlays/sea_sides_hand.json) and the
    waterfronts' water sides; the words and the readings' water rows no longer make them."""

    def setUp(self):
        # 1 a beach at (0,0), its way east to 2; 3 a room of land north of 1; nothing west or south of 1; 7 water south of 2.
        self.mm = {1: dict(room(0, 0, exs={'e': [2]}), desc='The Gulf of Lhun lies to the west. Hills to the north '
                                                             'rise like a sea of stone.'),
                   2: dict(room(1, 0, exs={'w': [1], 's': [7]}), desc=''), 3: dict(room(0, 1), desc=''),
                   7: dict(room(1, -1, 'WATER'), desc=''),
                   4: dict(room(5, 0, 'CAVERN'), desc='A dark lake lies to the south.'),
                   5: dict(room(9, 0), desc='The river is north of here, running west to the great ocean.'),
                   6: dict(room(12, 0), desc='Far to the west you can see the sea.')}
        self.keys = {i: 'k%d' % i for i in self.mm}

    def water(self, kind, side, basis='stated'):
        return {'features': [['water', 'kind', kind, basis, 'q'], ['water', 'where', 'beside_' + side, basis, 'q']]}

    def setUpHand(self, entries):
        saved = rs.load_sea_hand
        rs.load_sea_hand = lambda path=None: entries
        self.addCleanup(lambda: setattr(rs, 'load_sea_hand', saved))

    def test_no_sea_edge_from_words_or_rows(self):
        self.setUpHand({})
        rooms, _ = rs.plan(self.mm, self.keys, {'k6': self.water('lake', 'south'), 'k2': self.water('sea', 'west')}, {})
        for key in ('k1', 'k2', 'k4', 'k5', 'k6'):
            self.assertNotIn('side_kinds', rooms.get(key, {}), key)

    def test_hand_list(self):
        # open_sea: every side without a way (1's east has its way to 2, left as it is); sea_cliff: the sides named, with
        # `cliff`; through_way opens a side with a way.
        for i in (1, 2, 6):
            self.mm[i]["server"] = str(100 + i)
        self.setUpHand({'mume:101': {'treatment': 'open_sea', 'evidence': 'e'},
                        'mume:106': {'treatment': 'sea_cliff', 'sides': ['west'], 'evidence': 'c'},
                        'mume:102': {'treatment': 'open_sea', 'sides': ['south'], 'through_way': True, 'evidence': 'w'}})
        rooms, _ = rs.plan(self.mm, self.keys, {}, {})
        self.assertEqual(sorted(rooms['k1']['side_kinds']), ['north', 'south', 'west'])
        self.assertEqual(rooms['k1']['boundaries'], {'north': 'none', 'south': 'none', 'west': 'none'})
        self.assertTrue(rooms['k6']['side_kinds']['west']['cliff'])
        self.assertNotIn('cliff', rooms['k1']['side_kinds']['west'])
        self.assertEqual(sorted(rooms['k2']['side_kinds']), ['south'])

    def test_waterfront_sides_hand_and_blocked(self):
        fronts = {'k2': {'waterfront': {'kind': 'pier', 'water_sides': ['west', 'south', 'east']}}}
        rooms, _ = rs.plan(self.mm, self.keys, {}, {}, waterfronts=fronts)
        # A waterfront's water side counts even with a way through it (south, into the water room); never with a land
        # room across (west).
        self.assertEqual(sorted(rooms['k2']['side_kinds']), ['east', 'south'])
        rooms, report = rs.plan(self.mm, self.keys, {}, {'k1': {'west': ('stone', 'readings.json')}})
        self.assertNotIn('k1', rooms)
        # A beach's blocked row keeps its usual side now (the user: "Rooms like 108298, 1368, 1367 should have a wall to
        # the west").
        self.setUpHand({})
        rooms, report = rs.plan(self.mm, self.keys, {'k1': reading(['west', 'cliff', 'stated', 'cliffs'])}, {})
        self.assertNotEqual(rooms['k1']['boundaries'], {'west': 'none'})


class Gates(unittest.TestCase):
    """Hedge-and-gate (the user, 2026-10-04): a door in open country the words call a gate, wicket or fence."""

    def door(self, x, y, d, to, terrain='FIELD', desc='', name=''):
        return {'at': [x, y, 0], 'terrain': terrain, 'exs': {d: [to]}, 'xf': {d: {'DOOR'}}, 'door': {d: name} if name else {},
                'desc': desc, 'name': 'r'}

    def plan(self, mm):
        keys = {i: 'k%d' % i for i in mm}
        return rs.plan(mm, keys, {}, {})

    def test_fence_gate_on_both_rooms(self):
        mm = {1: self.door(0, 0, 's', 2, desc='A sturdy wooden fence stands to the south, while dense thorny bushes grow '
                                              'to the north.'),
              2: self.door(0, -1, 'n', 1, desc='A tall fence surrounds this place.')}
        rooms, report = self.plan(mm)
        self.assertEqual(rooms['k1']['side_kinds']['south']['kind'], 'fence')
        self.assertTrue(rooms['k1']['side_kinds']['south']['gate'])
        self.assertEqual(rooms['k2']['side_kinds']['north']['kind'], 'fence')
        self.assertEqual(rooms['k1']['boundaries'], {'south': 'hedge'})
        self.assertEqual(rooms['k2']['boundaries'], {'north': 'hedge'})

    def test_hedge_gate_and_name(self):
        mm = {1: self.door(0, 0, 'e', 2, desc='To the east, an old gate stands in a narrow opening between dense bushes.'),
              2: self.door(1, 0, 'w', 1), 3: self.door(5, 5, 'n', 9, name='wicket')}
        rooms, _ = self.plan(mm)
        self.assertEqual(rooms['k1']['side_kinds']['east']['kind'], 'hedge')
        self.assertEqual(rooms['k2']['side_kinds']['west']['kind'], 'hedge')
        self.assertEqual(rooms['k3']['side_kinds']['north']['kind'], 'fence')

    def test_not_a_wooden_gate_or_in_town(self):
        mm = {1: self.door(0, 0, 's', 2, desc='An iron gate stands to the south.'), 2: self.door(0, -1, 'n', 1),
              3: self.door(10, 0, 'n', 4, desc='A gate leads north.'), 4: self.door(10, 1, 's', 3, terrain='CITY'),
              5: self.door(20, 0, 'n', 6, desc='The road runs through the Gates of Isengard to the north.'),
              6: self.door(20, 1, 's', 5), 7: self.door(30, 0, 'w', 8, desc='Far to the west a fence pokes over the brush.'),
              8: self.door(29, 0, 'e', 7), 9: self.door(40, 0, 'e', 10, desc='Weeds grow to the east, and a fence runs north.'),
              10: self.door(41, 0, 'w', 9)}
        rooms, _ = self.plan(mm)
        self.assertEqual(rooms, {})

    def test_not_through_a_hand_side(self):
        mm = {1: self.door(0, 0, 's', 2, desc='A gate to the south.'), 2: self.door(0, -1, 'n', 1)}
        rooms, report = rs.plan(mm, {1: 'k1', 2: 'k2'}, {}, {'k2': {'north': ('stone', 'readings.json')}})
        self.assertEqual(rooms, {})


class Shipped(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(LAYER, encoding='utf-8') as f:
            cls.layer = json.load(f)
        cls.rooms = cls.layer['rooms']

    def test_pinned_rooms(self):
        # Outside the Walls of Fornost (116671): "walls of Fornost dominate", west. Built, so not the land's to decide.
        self.assertEqual(self.rooms['mume:3283327']['boundaries'], {'west': 'stone'})

    def test_hand_sides_left_out(self):
        for name in ('readings.json', 'layout_hand.json'):
            with open(os.path.join(ROOT, 'data', 'overlays', name), encoding='utf-8') as f:
                hand = json.load(f).get('rooms', {})
            for key, entry in hand.items():
                for side in (entry.get('boundaries') or {}) if isinstance(entry, dict) else ():
                    self.assertNotIn(side, self.rooms.get(key, {}).get('boundaries', {}), (name, key, side))

    def test_pinned_sea_edges(self):
        # Along a Rocky Beach (1367): "The Gulf of Lhun lies to the west", and Near a Dock (the sea) north; Grand Quay (1651), west; Fishing Pier (1618),
        # its water sides north and east (no room across, no way through: the Grey Havens' gulf has no rooms). River Delta (359): the gulf south alone,
        # Forlond's town east. The quays of both Havens whose words place the gulf: 1720, 1714, 1728, 1729, 1665, 1666, 1667, 1650, 1646.
        for key, sides in (('mume:2289376', ['west']), ('mume:14514991', ['east', 'north']), ('mume:11277284', ['west']),
                           ('mume:677294', ['south']), ('mume:5275838', ['east', 'south']), ('mume:10309700', ['south']),
                           ('mume:3651667', ['east', 'south']), ('mume:1028142', ['south']), ('mume:4072440', ['north']),
                           ('mume:8640173', ['north']), ('mume:1062669', ['north']), ('mume:12674304', ['west']),
                           ('mume:11274839', ['north', 'south'])):
            self.assertEqual(sorted(self.rooms[key]['side_kinds']), sides, key)
            for side in sides:
                self.assertEqual(self.rooms[key]['boundaries'][side], 'none', key)
        # Small Beach (1770) south into the Sparkling Pond, by the user's word, through its way.
        self.assertIn('hand (open_sea): the user', self.rooms['mume:16419381']['side_kinds']['south']['evidence'])
        # Tall Cliff (110681) west over Roaring Surf: the hand list's sea cliff.
        self.assertIn('hand (sea_cliff)', self.rooms['mume:15987590']['side_kinds']['west']['evidence'])
        # The beaches keep their usual sides (the user, 2026-10-04): Along a Rocky Beach (1367), Along a Beach (1368),
        # Sandy Beach (108298).
        for key in ('mume:4796212', 'mume:1215369', 'mume:272826'):
            for fine in self.rooms.get(key, {}).get('side_kinds', {}).values():
                self.assertNotEqual(fine['kind'], 'sea_edge', key)
        # Not sea edges: Westward Slope (7339, a river's sentence), At a Twisted Tree (115303, "at bay"), Halls of
        # Awaiting (18052, a hall facing the sea), By the Stinking Pool (4015, indoors).
        for key in ('mume:14441946', 'mume:10249548', 'mume:4489332', 'mume:16425849'):
            self.assertNotIn('side_kinds', self.rooms.get(key, {}), key)

    def test_pinned_sea_cliffs(self):
        # The user, 2026-10-04 ("Yes, cliff face to the water"): the cliff tops over the sea are sea edges with `cliff`,
        # still open (boundaries none). Bend in the Cliff Path (255) north and west, Path above the Cliffs (256), Tall
        # Cliff (110681), High above the Gulf (110680), Rocky Shoreline (110593, "a low cliff ... its base eroded"),
        # Cliffs (7442, over its lake). Not a beach: Along a Rocky Beach (1367), Sandy Beach (108298).
        cliffs = sorted((key, side) for key, entry in self.rooms.items() for side, fine in entry.get('side_kinds', {}).items()
                        if fine.get('cliff'))
        self.assertEqual(cliffs, sorted([('mume:10194472', 'north'), ('mume:10194472', 'west'), ('mume:11277284', 'west'),
                                         ('mume:15987590', 'west'), ('mume:4715041', 'west'), ('mume:11574972', 'north'),
                                         ('mume:10790904', 'south')]))
        for key, side in cliffs:
            self.assertEqual(self.rooms[key]['boundaries'][side], 'none', key)
        for key in ('mume:4796212', 'mume:272826'):
            for fine in self.rooms.get(key, {}).get('side_kinds', {}).values():
                self.assertNotIn('cliff', fine, key)

    def test_sea_cliff_words(self):
        self.assertTrue(rs.sea_cliff({'name': 'Tall Cliff', 'desc': ''}))
        self.assertTrue(rs.sea_cliff({'name': 'x', 'desc': 'The land ends abruptly in a tall cliff that drops away.'}))
        self.assertFalse(rs.sea_cliff({'name': 'Deep Valley', 'desc': 'A lake fed by falls that dance down the cliff walls.'}))
        self.assertFalse(rs.sea_cliff({'name': 'Beach', 'desc': 'Waves lap the sand below the dunes.'}))

    def test_pinned_finer_kinds(self):
        # Grazing Land (110579): "A sturdy wooden fence stands to the south", its door south into Small Paddock (110582,
        # "broken only by a gate in the north"): a fence with a gate on both rooms, hedge underneath.
        for key, side in (('mume:12772775', 'south'), ('mume:12233643', 'north')):
            self.assertEqual(self.rooms[key]['side_kinds'][side]['kind'], 'fence', key)
            self.assertTrue(self.rooms[key]['side_kinds'][side]['gate'], key)
            self.assertEqual(self.rooms[key]['boundaries'][side], 'hedge', key)
        counts = {}
        for entry in self.rooms.values():
            for fine in entry.get('side_kinds', {}).values():
                counts[fine['kind']] = counts.get(fine['kind'], 0) + 1
        for kind in ('cliff', 'scree', 'thorns', 'wood_edge', 'brush', 'fence', 'ruin_wall', 'bank'):
            self.assertGreater(counts.get(kind, 0), 0, kind)

    def test_crag_and_bank_come_from_their_words(self):
        # A bank from a slope or bank of earth, never from a rocky word (the user, 2026-10-04); no crag is written (FEAT.226: a
        # crag was a cliff the flat-land veto lowered).
        counts, words = {}, {}
        for key, entry in self.rooms.items():
            for side, fine in entry.get('side_kinds', {}).items():
                kind = fine['kind'] + (' gate' if fine.get('gate') else '')
                counts[kind] = counts.get(kind, 0) + 1
                if fine['kind'] in ('crag', 'bank'):
                    words.setdefault(fine['kind'], []).append(fine['evidence'])
        for kind in ('cliff', 'scree'):
            self.assertGreater(counts.get(kind, 0), 0, kind)
        self.assertNotIn('crag', counts)
        # No pinned counts of each kind (AGENTS.md principle 2: tests guard rules, not map state; they moved with every map edit).
        for evidence in words['bank']:
            for part in evidence.split(' | '):
                if rs.mapped(part.split(' (')[0].strip())[1] == 'bank':
                    self.assertNotRegex(part, word_lists.SIDES_ROCKY, evidence)

    def test_only_known_kinds_with_provenance(self):
        self.assertEqual(self.layer['schema'], 3)
        for key, entry in self.rooms.items():
            self.assertLessEqual(set(entry), {'boundaries', 'note', 'side_kinds'}, key)
            self.assertTrue(entry['note'].startswith('reading (tools/readings_sides.py'), key)
            for side, fine in entry.get('side_kinds', {}).items():
                self.assertTrue(fine['evidence'], key)
                self.assertLessEqual(set(fine), {'kind', 'evidence', 'height', 'along', 'gate', 'cliff'}, key)
                if 'cliff' in fine:
                    self.assertEqual((fine['kind'], fine['cliff']), ('sea_edge', True), key)
                if fine['kind'] == 'sea_edge':
                    self.assertEqual(entry['boundaries'][side], 'none', key)
                else:
                    self.assertEqual(entry['boundaries'][side], rs.FINE_COARSE[fine['kind']], key)
                self.assertIn(fine.get('height', 'low'), ('low', 'high'), key)
            for side, kind in entry['boundaries'].items():
                self.assertIn(side, rs.SIDES, key)
                sea = entry.get('side_kinds', {}).get(side, {}).get('kind') == 'sea_edge'
                self.assertIn(kind, ('stone', 'rock', 'hedge') if not sea else ('none',), key)
                if kind == 'stone':
                    for part in entry['note'].split(' | '):
                        if part.startswith(side + ' '):
                            self.assertNotRegex(part, r'\b(?:cliff|rock|thorns|forest|hedge|boulders)\b (?:\(|$)',
                                                key)


def _default_map():
    from bake import world_bake  # noqa: E402  (the map ./run.sh loads: MUME_MAP, else map.conf's adra.xml beside the main checkout)
    return world_bake.default_map()


MAP = _default_map()


@unittest.skipUnless(os.path.exists(MAP), 'no map at %s' % MAP)
class OnTheShippedInputs(unittest.TestCase):
    """The shipped layer against the tool run on the shipped inputs (the readings, the hand layers, the map; not the land).
    Run tools/readings_sides.py after a change of them."""

    @classmethod
    def setUpClass(cls):
        with open(LAYER, encoding='utf-8') as f:
            cls.shipped = json.load(f)['rooms']
        rooms, _report = rs.build(MAP)
        cls.built = json.loads(json.dumps(rooms))
        cls.mm = rs.rr.load(MAP)
        keys, _ = rs.rr.by_key(cls.mm)
        cls.index = {k: i for i, k in keys.items()}

    def test_the_shipped_layer_is_what_the_tool_builds(self):
        added = sorted(set(self.built) - set(self.shipped))
        gone = sorted(set(self.shipped) - set(self.built))
        changed = sorted(k for k in set(self.built) & set(self.shipped) if self.built[k] != self.shipped[k])
        self.assertEqual((added, gone, changed), ([], [], []),
                         'data/overlays/readings_sides.json is not what tools/readings_sides.py builds from the shipped inputs '
                         '(added, gone, changed rooms); run the tool again')


class ClientTwin(unittest.TestCase):
    """RoomBorders' three lists (src/runtime/rooms/room_borders.gd) read what readings_sides.py reads: the client says "the same
    lists as tools/readings_sides.py", so a change to one fails here until the other follows (ARCH.25); the client's are in
    data/vocab/room_words.json now (WordLists)."""

    @staticmethod
    def gd_const(name):
        with open(os.path.join(ROOT, 'data', 'vocab', 'room_words.json')) as handle:
            return json.load(handle)['room_borders.' + name]

    def test_same_lists(self):
        for gd, py in (('NATURAL_WALLS', word_lists.SIDES_NATURAL_PHRASE), ('NATURAL_LAND', rs.LAND_WORDS), ('BUILT_WORDS', rs.BUILT_WORDS)):
            self.assertEqual(self.gd_const(gd), '(?i)' + py.pattern, gd)
            self.assertTrue(py.flags & re.I, gd)


if __name__ == '__main__':
    unittest.main()
