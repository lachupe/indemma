"""tools/readings_materials.py (TODO Y.21): the readings' wall and floor materials, masonry by culture, wear and the rugs
the words name per room as data/overlays/readings_materials.json (loaded and drawn since step 2).

Synthetic rooms pin the keyword pass (the first material named wins, the finish and the cave pick the stone kind),
what is not the walls (a bridge's material, a floor's), MMapper's terrain as a hard fact (no timber in a cave, a
cave's rock floor and an outdoor field's grass not written), guesses dropped unless the region agrees, the building
fill, and culture and state only where something is built; the shipped layer is checked against the vocabulary.
"""
import collections
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_materials as rm  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_materials.json')


def room(exits=(), terrain='INDOORS', area='town', desc='', name='A Room'):
    return {'name': name, 'terrain': terrain, 'area': area, 'desc': desc, 'flags': {},
            'exs': {'n': list(exits)}, 'xf': {'n': set()}}


def reading(features=(), ground=('boards', 'guess'), indoors=True, sky='roofed', landform='building'):
    return {'text_hash': 'h', 'features': [list(f) for f in features],
            'verdicts': {'ground': list(ground), 'indoors': [indoors, 'stated'], 'sky': [sky, 'stated'],
                         'landform': [landform, 'stated']}}


class WallsTheWordsName(unittest.TestCase):
    def walls(self, desc):
        got = rm.walls_of(room(desc=desc), reading(), collections.Counter())
        return got and got[:2]

    def test_wood_said_of_the_walls_or_of_the_building_is_read(self):
        for desc in ('Floor, walls and ceiling are all made of well polished, creaking,\nwooden boards.',
                     'This wooden hut must once have been clean.',
                     'This is a small wooden building.',
                     'The walls and the roof of this small shack are of a dark wood.',
                     'The planks that form the walls look like mahogany.'):
            self.assertEqual(self.walls(desc), ('timber', 'desc'), desc)

    def test_wood_that_is_not_the_walls_is_not_read(self):
        for desc in ('Thick wooden beams hold the ceiling.', 'A wooden table stands by the wall.',
                     'The walls are lined with pegs.', 'The bare wooden floor is marked.'):
            self.assertIsNone(self.walls(desc), desc)


class WordsOverAReading(unittest.TestCase):
    def walls(self, desc, material, quote, terrain='INDOORS'):
        read = reading([('built', 'material', material, 'stated', quote)])
        got = rm.walls_of(room(desc=desc, terrain=terrain), read, collections.Counter())
        return got and got[0]

    def test_walls_named_in_the_words_beat_a_reading_of_something_else(self):
        for desc, material, quote, kind in (
                ('Massive oak timbers frame the interior. All along the granite walls are shelves.',
                 'oak timbers and granite', 'Massive oak timbers frame the', 'dressed_stone'),
                ('Wooden planks, filled with jars, have been attached to the stone walls.',
                 'planks with jars', 'Wooden planks, filled with', 'dressed_stone'),
                ('The ceiling is of thick boards, while the walls are of hard-packed dirt.',
                 'timber and packed earth', 'hard-packed dirt.', 'earth'),
                ('All other walls are made from finely cut wooden planks.',
                 'stone and timber', 'finely cut wooden planks', 'timber')):
            self.assertEqual(self.walls(desc, material, quote), kind, desc)

    def test_a_reading_its_own_quote_of_the_house_contradicts_gives_way(self):
        for desc, material, quote, kind in (
                ('The door leads out to the stone building to the east.',
                 'timber, stone', 'the stone building to the east', 'dressed_stone'),
                ('To the north is a small wooden cottage.',
                 'stone and wood', 'a small wooden cottage', 'timber')):
            self.assertEqual(self.walls(desc, material, quote), kind, desc)

    def test_a_reading_of_the_walls_or_words_naming_two_materials_stand(self):
        for desc, material, quote, kind in (
                ('Propped against a black stone wall, this wooden contraption leans.',
                 'timber against black stone wall', 'Propped against a black stone wall', 'timber'),
                ('The walls were made of natural stones, placed into the earthen walls.',
                 'stone and slate', 'natural stones and pieces of rock', 'rough_stone')):
            self.assertEqual(self.walls(desc, material, quote), kind, desc)


    def test_what_the_words_call_the_floor_is_no_wall(self):
        self.assertIsNone(self.walls('A carpet rests atop a floor of thick, hardened rock. To the west lies a passage.',
                                     'hardened rock', 'thick, hardened rock'))
        self.assertEqual(self.walls('The walls and floor are made of thick, hardened rock.',
                                    'hardened rock', 'thick, hardened rock'), 'rough_stone')

    def test_what_the_words_build_the_roof_of_is_no_wall(self):
        self.assertIsNone(self.walls('The air is humid. The roof is made of many small bricks, arched.',
                                     'brick', 'many small bricks'))
        self.assertEqual(self.walls('The walls and roof are made of many small bricks.',
                                    'brick', 'many small bricks'), 'brick')


class FlowIsNoRushes(unittest.TestCase):
    def floor(self, desc):
        got = rm.floor_of(room(desc=desc), reading(ground=()), collections.Counter())
        return got and got[0]

    def test_rushes_as_a_verb_lays_no_floor(self):
        for desc in ('A dank draft rushes past the wooden spikes.', 'The stream rushes through a narrow tunnel.'):
            self.assertIsNone(self.floor(desc), desc)
        self.assertEqual(self.floor('Fresh rushes cover the hall.'), 'rushes')


class Words(unittest.TestCase):
    def test_first_material_wins(self):
        self.assertEqual(rm.wall_kind('stone and timber', False), 'dressed_stone')
        self.assertEqual(rm.wall_kind('timber and stone', False), 'timber')
        self.assertEqual(rm.wall_kind('white marble', False), 'marble')
        self.assertEqual(rm.wall_kind('reddish bricks', False), 'brick')
        self.assertEqual(rm.wall_kind('coarse canvas on poles', False), 'hide')
        self.assertEqual(rm.wall_kind('whitewashed plaster', False), 'wattle')
        self.assertEqual(rm.wall_kind('packed earth', False), 'earth')

    def test_stone_by_finish_and_place(self):
        self.assertEqual(rm.wall_kind('rough stone', False), 'rough_stone')
        self.assertEqual(rm.wall_kind('granite', False), 'dressed_stone')
        self.assertEqual(rm.wall_kind('rock', False), 'rough_stone')
        self.assertEqual(rm.wall_kind('rock', True), 'living_rock')
        self.assertEqual(rm.wall_kind('rock', True, 'chiselled out of the solid rock'), 'hewn_rock')
        self.assertEqual(rm.wall_kind('rock', False, '', under_rock=True), 'hewn_rock')
        self.assertEqual(rm.wall_kind('dark stone blocks with mortar', True), 'dressed_stone')
        self.assertEqual(rm.wall_kind('rough, untooled', True), 'living_rock')
        self.assertIsNone(rm.wall_kind('featureless', False))

    def test_floor_words(self):
        self.assertEqual(rm.floor_kind('boards'), 'planks')
        self.assertEqual(rm.floor_kind('mosaic'), 'tiles')
        self.assertEqual(rm.floor_kind('straw'), 'rushes')
        self.assertEqual(rm.floor_kind('stone'), 'flagstones')
        self.assertEqual(rm.floor_kind('stone', cave=True), 'rock')
        self.assertEqual(rm.floor_kind('flagstones', cave=True), 'flagstones')
        self.assertEqual(rm.tone_of('black basalt'), 'dark')

    def test_gravel_is_its_own_floor(self):
        for words in ('gravel', 'grey gravel', 'gravelled path', 'pebbles', 'a pebble beach', 'shingle', 'crushed stone'):
            self.assertEqual(rm.floor_kind(words), 'gravel', words)
        self.assertEqual(rm.floor_kind('sand'), 'sand')
        self.assertEqual(rm.floor_kind('sand and gravel'), 'sand')
        self.assertEqual(rm.floor_kind('gravel and sand'), 'gravel')
        self.assertEqual(rm.floor_kind('loose stones'), 'rock')
        self.assertIn('gravel', rm.FLOORS)


class Plan(unittest.TestCase):
    def setUp(self):
        self.saved = rm.rr.text_hash
        rm.rr.text_hash = lambda mm, i: 'h'

    def tearDown(self):
        rm.rr.text_hash = self.saved

    def run_plan(self, mm, readings, masonry=None, area_region=None, legend_of=None):
        return rm.plan(mm, {'k:%d' % i: i for i in mm}, {'k:%d' % i: r for i, r in readings.items()},
                       masonry or {}, area_region or {}, legend_of=legend_of)

    def test_walls_and_floor(self):
        mm = {1: room()}
        rooms, _ = self.run_plan(mm, {1: reading([('built', 'walls_inside', 'wooden panels', 'stated', 'oak panels')],
                                                 ground=('boards', 'stated', 'the floorboards creak'))})
        m = rooms['k:1']['materials']
        self.assertEqual((m['walls'], m['floor']), ('timber', 'planks'))
        self.assertNotIn('family', m)
        self.assertEqual(m['how'], {'walls': 'stated', 'floor': 'stated', 'roof': 'implied'})
        self.assertEqual(m['roof'], 'timber')
        self.assertTrue(m['evidence'].startswith(rm.EVIDENCE))

    def test_a_tent_has_cloth_walls_and_lends_none(self):
        mm = {1: room(('2',), name='Large Tent', desc='The thick fabric does not allow much light to enter.'),
              2: room(('1',), name='A Store'),
              3: room(name='A Stable', desc='Horses stand at the back of the tent.'),
              4: room(('5',), name='Tent Hall'), 5: room(('4',), name='A Hall'),
              6: room(name='Under a Hide Roof', desc='This tent shows signs of being well used.'),
              7: room(name='Before a Large Tent', terrain='FIELD')}
        mm[1]['exs'], mm[2]['exs'] = {'n': [2]}, {'n': [1]}
        mm[4]['exs'], mm[5]['exs'] = {'n': [5]}, {'n': [4]}
        silent = reading()
        outside = reading(indoors=False, sky='open', landform='plain')
        stone = reading([('built', 'walls_inside', 'dressed stone', 'stated', 'walls of dressed stone')])
        rooms, _ = self.run_plan(mm, {1: silent, 2: silent, 3: silent, 4: silent, 5: stone, 6: silent, 7: outside})
        walls = {key: entry['materials'].get('walls') for key, entry in rooms.items()}
        for key in ('k:1', 'k:3', 'k:4', 'k:6'):
            self.assertEqual(walls.get(key), 'hide', key)
        self.assertIsNone(walls.get('k:2'), 'a tent lends the house beside it no walls')
        self.assertEqual(walls.get('k:5'), 'dressed_stone', 'words decide first')
        self.assertIsNone(walls.get('k:7'), 'a room outside a tent is not in it')
        self.assertIn('Under a Hide Roof', rooms['k:6']['materials']['evidence'])

    def test_a_tent_takes_its_own_stated_walls_over_cloth(self):
        mm = {1: room(name='A Tent')}
        rooms, _ = self.run_plan(mm, {1: reading([('built', 'walls_inside', 'timber', 'stated', 'plank walls')])})
        self.assertEqual(rooms['k:1']['materials']['walls'], 'timber')

    def test_rug_where_the_words_name_it(self):
        mm = {1: room(desc='A thick red carpet covers the floor.'), 2: room(desc='The floor is bare.'),
              3: room(desc='A green carpet of moss covers the floor.')}
        rooms, _ = self.run_plan(mm, {
            1: reading(ground=('carpet', 'stated', 'A thick red carpet covers')),
            2: reading(ground=('carpet', 'stated', 'A thick red carpet covers')),
            3: reading(ground=('carpet', 'stated', 'A green carpet of moss'))})
        self.assertEqual(rooms['k:1']['materials']['rug'], 'A thick red carpet covers')
        self.assertNotIn('rug', rooms['k:2']['materials'])
        self.assertNotIn('rug', rooms['k:3']['materials'])

    def test_rugged_is_no_rug(self):
        self.assertIsNone(rm.DESC_FLOOR.search('the rugged stone walls rise'))
        self.assertIsNotNone(rm.DESC_FLOOR.search('a rug lies here'))

    def test_rock_the_water_shaped_is_the_living_rock(self):
        smooth = reading([('built', 'walls_inside', 'smooth rock', 'stated', 'consists of smooth rock')],
                         indoors=True, sky='under_rock', landform='tunnel_')
        passage = room(terrain='WATER', desc='The entire passage consists of smooth rock, undoubtedly molded by\nwater.')
        self.assertEqual(rm.walls_of(passage, smooth, collections.Counter())[0], 'living_rock')
        for desc in ('The entire passage consists of smooth rock.',
                     'The smooth rock, polished by the water, was hewn by the dwarves.'):
            self.assertEqual(rm.walls_of(room(terrain='WATER', desc=desc), smooth, collections.Counter())[0], 'hewn_rock', desc)

    def test_not_the_walls(self):
        mm = {1: room(terrain='FIELD'), 2: room()}
        count = collections.Counter()
        bridge = reading([('built', 'material', 'timber', 'stated', 'A sturdy wooden bridge')], indoors=False, sky='open')
        self.assertIsNone(rm.walls_of(mm[1], bridge, count))
        floor = reading([('built', 'material', 'marble', 'stated', 'features marble floors')], ground=('x', 'guess'))
        self.assertIsNone(rm.walls_of(mm[2], floor, count))
        self.assertEqual(rm.floor_of(mm[2], floor, count)[0], 'marble')
        self.assertEqual(count['walls: a material of the floor (taken for the floor)'], 1)

    def test_terrain_is_hard(self):
        mm = {1: room(terrain='TUNNEL'), 2: room(terrain='FIELD')}
        rooms, report = self.run_plan(mm, {
            1: reading([('built', 'walls_inside', 'timber', 'stated', 'timber props')], ground=('rock', 'stated', 'x'),
                       sky='under_rock', landform='tunnel'),
            2: reading(ground=('dirt', 'stated', 'x'), indoors=False, sky='open', landform='plain')})
        self.assertEqual(rooms, {})
        self.assertEqual(report['counts']['walls: timber in a cave (the terrain says rock)'], 1)
        self.assertEqual(report['counts']["floor: rock in a cave (the terrain's own)"], 1)
        self.assertEqual(report['counts']["floor: natural ground outdoors (the terrain's own)"], 1)

    def test_a_street_keeps_its_ground(self):
        street = dict(indoors=False, sky='open', landform='town')
        mm = {1: room(terrain='CITY'), 2: room(terrain='CITY'), 3: room(terrain='CITY'), 4: room(terrain='FIELD'),
              5: room(terrain='CITY'), 6: room(terrain='CITY')}
        rooms, report = self.run_plan(mm, {
            1: reading(ground=('mud', 'stated', 'More a muddy trail'), **street),
            2: reading(ground=('gravel', 'stated', 'The gravel road leads north'), **street),
            3: reading(ground=('stones', 'stated', 'loose stones'), **street),
            4: reading(ground=('dirt', 'stated', 'x'), indoors=False, sky='open', landform='plain'),
            5: reading(ground=('sand', 'stated', 'a sandy lane'), **street),
            6: reading(ground=('rocky', 'stated', 'a lane of rounded pebbles'), **street)})
        self.assertEqual(rooms['k:1']['materials']['floor'], 'earth')
        self.assertEqual(rooms['k:2']['materials']['floor'], 'gravel')
        self.assertNotIn('k:3', rooms)
        self.assertNotIn('k:4', rooms)
        self.assertEqual(rooms['k:5']['materials']['floor'], 'sand')
        self.assertEqual(rooms['k:6']['materials']['floor'], 'gravel')
        self.assertEqual(report['counts']["floor: no floor of its own on a street (rock)"], 1)

    def test_gravel_under_a_roof_or_rock_and_none_in_the_open(self):
        cave = dict(sky='under_rock', landform='tunnel')
        mm = {1: room(terrain='TUNNEL'), 2: room(terrain='TUNNEL'), 3: room(), 4: room(terrain='FIELD')}
        rooms, _ = self.run_plan(mm, {
            1: reading(ground=('gravel', 'stated', 'a bed of gravel'), **cave),
            2: reading(ground=('rock', 'stated', 'fallen rocks and gravel lie about'), **cave),
            3: reading(ground=('shingle', 'stated', 'shingle crunches underfoot')),
            4: reading(ground=('gravel', 'stated', 'x'), indoors=False, sky='open', landform='plain')})
        self.assertEqual(rooms['k:1']['materials']['floor'], 'gravel')
        self.assertEqual(rooms['k:2']['materials']['floor'], 'gravel')
        self.assertEqual(rooms['k:3']['materials']['floor'], 'gravel')
        self.assertNotIn('k:4', rooms)

    def test_a_water_room_keeps_a_bed_its_words_name(self):
        water = dict(indoors=False, sky='open', landform='river')
        mm = {1: room(terrain='WATER'), 2: room(terrain='SHALLOW'), 3: room(terrain='RAPIDS'), 4: room(terrain='WATER'),
              5: room(terrain='SHALLOW'), 6: room(terrain='FIELD'), 7: room(terrain='WATER')}
        rooms, _ = self.run_plan(mm, {
            1: reading(ground=('gravel', 'stated', 'Gravel glistens from the clear water'), **water),
            2: reading(ground=('stones', 'stated', 'a bed of pebbles'), **water),
            3: reading(ground=('rock', 'stated', 'over shingle and stones'), **water),
            4: reading(ground=('sand', 'stated', 'a sandy bottom'), **water),
            5: reading(ground=('mud', 'stated', 'a muddy bottom'), **water),
            6: reading(ground=('gravel', 'stated', 'x'), indoors=False, sky='open', landform='plain'),
            7: reading(ground=('rock', 'stated', 'the rocky bottom'), **water)})
        floor = {k: v['materials'].get('floor') for k, v in rooms.items()}
        self.assertEqual([floor.get('k:%d' % i) for i in range(1, 8)], ['gravel', 'gravel', 'gravel', 'sand', None, None, None])

    def test_a_water_bed_is_no_vote_on_its_area(self):
        water = dict(indoors=False, sky='open', landform='river')
        mm = {i: room(terrain='SHALLOW') for i in range(1, 6)}
        mm[6] = room()
        readings = {i: reading(ground=('gravel', 'stated', 'a gravel bed'), **water) for i in range(1, 6)}
        readings[6] = reading(ground=('gravel', 'guess'))
        rooms, _ = self.run_plan(mm, readings)
        self.assertEqual([rooms['k:%d' % i]['materials']['floor'] for i in range(1, 6)], ['gravel'] * 5)
        self.assertNotIn('floor', rooms.get('k:6', {}).get('materials', {}))

    def test_broken_paving_by_the_words(self):
        street = dict(indoors=False, sky='open', landform='town')
        mm = {1: room(terrain='CITY', desc='The paved street is quite broken and covered with mud and rubbish.'),
              2: room(terrain='CITY', desc='Thick mud lurches underfoot. A few stones poke out of the mud.'),
              3: room(terrain='CITY', desc='Some of the stones are missing from the rim of the well.'),
              4: room(terrain='CITY', desc='The cobblestones are clean and free of the usual mud.')}
        rooms, _ = self.run_plan(mm, {
            1: reading(ground=('paving', 'stated', 'The paved street'), **street),
            2: reading(ground=('mud', 'stated', 'Thick mud'), **street),
            3: reading(ground=('dirt', 'stated', 'dirt'), **street),
            4: reading(ground=('cobbles', 'stated', 'The cobblestones'), **street)})
        self.assertEqual(rooms['k:1']['materials']['floor'], 'broken')
        self.assertEqual(rooms['k:1']['materials']['how']['floor'], 'desc')
        self.assertEqual(rooms['k:2']['materials']['floor'], 'broken')
        self.assertEqual(rooms['k:3']['materials']['floor'], 'earth', 'damaged stones on a dirt street are no paving')
        self.assertEqual(rooms['k:4']['materials']['floor'], 'cobbles')

    def test_one_road_one_paving(self):
        street = dict(indoors=False, sky='open', landform='town')
        chain = {1: [2], 2: [1, 3], 3: [2, 4, 6], 4: [3, 5], 5: [4], 6: [3]}
        mm = {}
        for i, links in chain.items():
            r = room(terrain='CITY', name='Side Lane' if i == 6 else 'Old Road')
            r['exs'] = {d: [t] for d, t in zip('nesw', links)}
            r['xf'] = {d: set() for d in r['exs']}
            mm[i] = r
        rooms, report = self.run_plan(mm, {
            1: reading(ground=('cobbles', 'stated', 'Paved with large stones'), **street),
            2: reading(ground=('flagstones', 'stated', 'Paved with large stones'), **street),
            3: reading(ground=('flagstones', 'implied', 'paved'), **street),
            4: reading(ground=('x', 'guess'), **street),
            5: reading(ground=('mud', 'stated', 'a muddy track'), **street),
            6: reading(ground=('cobbles', 'stated', 'cobbles'), **street)})
        floor = {k: v['materials'].get('floor') for k, v in rooms.items()}
        self.assertEqual([floor.get('k:%d' % i) for i in (1, 2, 3)], ['flagstones'] * 3)
        self.assertEqual(rooms['k:1']['materials']['how']['floor'], 'road')
        self.assertIn('was cobbles', rooms['k:1']['materials']['evidence'])
        self.assertIn(floor.get('k:4'), ('flagstones', 'earth'), 'a silent room takes a floor its road names')
        self.assertEqual(rooms['k:4']['materials']['how']['floor'], 'road')
        self.assertEqual(floor.get('k:5'), 'earth')
        self.assertEqual(floor.get('k:6'), 'cobbles')

    def test_guess_needs_the_region(self):
        guess = reading([('built', 'material', 'stone', 'guess', '')], ground=('x', 'guess'))
        rooms, _ = self.run_plan({1: room(area='m')}, {1: guess})
        self.assertEqual(rooms, {})
        rooms, _ = self.run_plan({1: room(area='m')}, {1: guess}, {'moria': 'worked'}, {'m': 'moria'})
        self.assertEqual(rooms['k:1']['materials']['walls'], 'dressed_stone')
        self.assertEqual(rooms['k:1']['materials']['how']['walls'], 'region')

    def test_building_fill(self):
        mm = {1: room([2], name='The Hall'), 2: room([1, 3]), 3: room([2], terrain='FIELD')}
        rooms, _ = self.run_plan(mm, {
            1: reading([('built', 'walls_inside', 'brick', 'stated', 'brick walls')], ground=('x', 'guess')),
            2: reading(ground=('x', 'guess')),
            3: reading(ground=('x', 'guess'), indoors=False, sky='open')})
        self.assertEqual(rooms['k:2']['materials']['walls'], 'brick')
        self.assertEqual(rooms['k:2']['materials']['how']['walls'], 'building')
        self.assertIn('The Hall', rooms['k:2']['materials']['evidence'])
        self.assertNotIn('k:3', rooms)

    def test_a_legend_home_lends_no_walls_outside_its_space(self):
        mm = {
            1: room([2], name="Dhufa's Hideout"),
            2: room([1, 3], name='The Northern Last Homely Home'),
            3: room([2], name='White Platform with a Pavilion'),
            4: room([1], name="Dhufa's Bedroom"),
        }
        mm[1]['exs'] = {'n': [2, 4]}
        readings = {
            1: reading([('built', 'walls_inside', 'timber', 'stated', 'wooden, light-coloured room')], ground=('x', 'guess')),
            2: reading(ground=('x', 'guess')),
            3: reading(ground=('x', 'guess')),
            4: reading(ground=('x', 'guess')),
        }
        legend = {'k:1': 'space:dhufa-s-hideout', 'k:4': 'space:dhufa-s-hideout'}
        rooms, _ = self.run_plan(mm, readings, legend_of=legend)
        self.assertEqual(rooms['k:1']['materials']['walls'], 'timber')
        self.assertEqual(rooms['k:4']['materials']['walls'], 'timber')
        self.assertNotIn('walls', rooms.get('k:2', {}).get('materials', {}))
        self.assertNotIn('walls', rooms.get('k:3', {}).get('materials', {}))

    def test_a_cellar_below_lends_no_walls_to_the_room_above(self):
        def below(name):
            upper = dict(room(name='Ransacked Farmhouse'), exs={'d': [2]}, xf={'d': set()})
            lower = dict(room(name=name), exs={'u': [1]}, xf={'u': set()})
            return self.run_plan({1: upper, 2: lower}, {
                1: reading(ground=('x', 'guess')),
                2: reading([('built', 'walls_inside', 'earth', 'stated', 'earth walls')], ground=('x', 'guess'))})[0]
        self.assertNotIn('walls', below('Cellar beneath a Farmhouse').get('k:1', {}).get('materials', {}))
        self.assertNotIn('walls', below('Dark Basement').get('k:1', {}).get('materials', {}))
        self.assertEqual(below('Lower Hall')['k:1']['materials']['walls'], 'earth')

    def test_no_walls_or_floor_through_an_underground_passage(self):
        def linked(i, **ways):
            return dict(room(**ways.pop('as_')), exs={d: [t] for d, t in ways.items()}, xf={d: set() for d in ways})
        mm = {1: linked(1, as_={'name': 'Barn'}, s=2),
              2: linked(2, as_={'name': 'Store'}, n=1, d=3),
              3: linked(3, as_={'name': 'Passage', 'terrain': 'TUNNEL'}, u=2, w=4),
              4: linked(4, as_={'name': 'Stairs'}, e=3, u=5),
              5: linked(5, as_={'name': 'Hut'}, d=4)}
        silent = reading(ground=('x', 'guess'))
        hut = reading([('built', 'walls_inside', 'dressed stone', 'stated', 'walls of dressed stone'),
                       ('built', 'floor_material', 'flagstones', 'stated', 'a floor of flagstones')], ground=('x', 'guess'))
        rooms, _ = self.run_plan(mm, {1: silent, 2: silent, 3: silent, 4: silent, 5: hut})
        for i in (1, 2):
            materials = rooms.get('k:%d' % i, {}).get('materials', {})
            self.assertNotIn('walls', materials)
            self.assertNotIn('floor', materials)
        self.assertEqual(rooms['k:4']['materials']['walls'], 'dressed_stone')
        rooms, _ = self.run_plan(mm, {1: hut, 2: silent, 3: silent, 4: silent, 5: silent})
        self.assertEqual(rooms['k:2']['materials']['walls'], 'dressed_stone')
        for i in (4, 5):
            self.assertNotIn('walls', rooms.get('k:%d' % i, {}).get('materials', {}))

    def test_a_cellar_of_the_house_takes_the_house_walls(self):
        house = dict(room(name='Farmhouse'), exs={'d': [2]}, xf={'d': set()})
        cellar = dict(room(name='Cellar'), exs={'u': [1]}, xf={'u': set()})
        rooms, _ = self.run_plan({1: house, 2: cellar}, {
            1: reading([('built', 'walls_inside', 'brick', 'stated', 'brick walls')], ground=('x', 'guess')),
            2: reading(ground=('x', 'guess'))})
        self.assertEqual(rooms['k:2']['materials']['walls'], 'brick')

    def test_building_floor_fill(self):
        stated = [('built', 'floor_material', 'planks', 'stated', 'a floor of planks')]
        mm = {1: room([2, 3], name='The Front Room'), 2: room([1, 4, 5]), 3: room([1]),
              4: room([2], area='elsewhere'), 5: room([2], terrain='CAVERN')}
        rooms, _ = self.run_plan(mm, {
            1: reading(stated, ground=('x', 'guess')),
            2: reading(ground=('x', 'guess')),
            3: reading([('built', 'floor_material', 'flagstones', 'stated', 'a floor of flagstones')], ground=('x', 'guess')),
            4: reading(ground=('x', 'guess')),
            5: reading(ground=('x', 'guess'))})
        self.assertEqual(rooms['k:2']['materials']['floor'], 'planks')
        self.assertEqual(rooms['k:2']['materials']['how']['floor'], 'building')
        self.assertIn('The Front Room', rooms['k:2']['materials']['evidence'])
        self.assertEqual(rooms['k:3']['materials']['floor'], 'flagstones')
        self.assertEqual(rooms['k:3']['materials']['how']['floor'], 'stated')
        self.assertNotIn('floor', rooms.get('k:4', {}).get('materials', {}))
        self.assertNotIn('floor', rooms.get('k:5', {}).get('materials', {}))

    def test_coverings_stay_in_their_room(self):
        for covering in ('carpet', 'rushes'):
            mm = {1: room([2], name='The Parlour'), 2: room([1])}
            rooms, _ = self.run_plan(mm, {
                1: reading([('built', 'floor_material', covering, 'stated', 'a floor of %s' % covering)], ground=('x', 'guess')),
                2: reading(ground=('x', 'guess'))})
            self.assertEqual(rooms['k:1']['materials']['floor'], covering)
            self.assertNotIn('floor', rooms.get('k:2', {}).get('materials', {}))

    def test_a_work_room_keeps_its_rock_and_open_terrain_takes_nothing(self):
        planks = [('built', 'floor_material', 'planks', 'stated', 'a floor of planks')]
        dwarven = [('built', 'structures', 'forge', 'stated', 'a forge'), ('provenance', 'built_by', 'dwarven', 'stated', 'dwarves')]
        mm = {1: room([2, 3, 4], name='The Hall'), 2: room([1], name='The Smithy'),
              3: room([1], terrain='UNDERWATER'), 4: room([1], terrain='FOREST')}
        rooms, _ = self.run_plan(mm, {
            1: reading(planks, ground=('x', 'guess')),
            2: reading(dwarven, ground=('x', 'guess')),
            3: reading(ground=('x', 'guess')),
            4: reading(ground=('x', 'guess'))})
        self.assertEqual(rooms['k:2']['materials']['floor'], 'rock')
        self.assertEqual(rooms['k:2']['materials']['how']['floor'], 'implied')
        self.assertNotIn('floor', rooms.get('k:3', {}).get('materials', {}))
        self.assertNotIn('floor', rooms.get('k:4', {}).get('materials', {}))

    def test_a_timber_building_without_a_stated_floor_lays_planks(self):
        timber = [('built', 'walls_inside', 'timber', 'stated', 'oak panels')]
        stone = [('built', 'walls_inside', 'brick', 'stated', 'brick walls')]
        flags = [('built', 'floor_material', 'flagstones', 'stated', 'a floor of flagstones')]
        mm = {1: room([2]), 2: room([1, 3]), 3: room([2]), 4: room([5], area='stone'), 5: room([4, 6], area='stone'),
              6: room([5], area='stone'), 7: room([], area='own')}
        rooms, _ = self.run_plan(mm, {
            1: reading(timber, ground=('x', 'guess')), 2: reading(ground=('x', 'guess')),
            3: reading(timber, ground=('x', 'guess')), 7: reading(timber + flags, ground=('x', 'guess')),
            4: reading(stone, ground=('x', 'guess')), 5: reading(ground=('x', 'guess')), 6: reading(ground=('x', 'guess'))})
        self.assertEqual(rooms['k:1']['materials']['floor'], 'planks')
        self.assertEqual(rooms['k:2']['materials']['floor'], 'planks')
        self.assertEqual(rooms['k:3']['materials']['floor'], 'planks')
        self.assertEqual(rooms['k:7']['materials']['floor'], 'flagstones')
        for key in ('k:4', 'k:5', 'k:6'):
            self.assertNotIn('floor', rooms[key]['materials'])

    def test_building_fill_without_an_area(self):
        """FIX.653: a room with no area (found since the areas were drawn: A Cozy Bedroom behind a hidden door) is of its
        neighbours' area and takes its building's walls; it never carries walls between two named areas."""
        mm = {1: room([2], name='The Hall'), 2: room([1, 3], area=''), 3: room([2], area='')}
        rooms, _ = self.run_plan(mm, {
            1: reading([('built', 'walls_inside', 'timber', 'stated', 'oak panels')], ground=('x', 'guess')),
            2: reading(ground=('x', 'guess')),
            3: reading(ground=('x', 'guess'))})
        self.assertEqual(rooms['k:2']['materials']['walls'], 'timber')
        self.assertEqual(rooms['k:3']['materials']['walls'], 'timber')
        mm = {1: room([2], name='The Hall'), 2: room([1, 3], area=''), 3: room([2], area='elsewhere')}
        rooms, _ = self.run_plan(mm, {
            1: reading([('built', 'walls_inside', 'timber', 'stated', 'oak panels')], ground=('x', 'guess')),
            2: reading(ground=('x', 'guess')),
            3: reading(ground=('x', 'guess'))})
        self.assertEqual(rooms['k:2']['materials']['walls'], 'timber')
        self.assertNotIn('walls', rooms.get('k:3', {}).get('materials', {}))

    def test_culture_and_state(self):
        built = [('built', 'structures', 'hut', 'stated', 'a hut'),
                 ('provenance', 'built_by', 'elven_silvan', 'implied', 'woven branches'),
                 ('provenance', 'state', 'ruined', 'stated', 'crumbling')]
        rooms, _ = self.run_plan({1: room()}, {1: reading(built, ground=('x', 'guess'))})
        m = rooms['k:1']['materials']
        self.assertEqual((m['culture'], m['state']), ('silvan', 'ruined'))
        bare = [('provenance', 'built_by', 'dwarven', 'stated', 'dwarves'), ('provenance', 'state', 'lived_in', 'stated', 'x')]
        rooms, report = self.run_plan({1: room(terrain='FIELD')}, {1: reading(bare, ground=('x', 'guess'), indoors=False,
                                                                            sky='open')})
        self.assertEqual(rooms, {})
        guessed = [('built', 'structures', 'hut', 'stated', 'a hut'), ('provenance', 'built_by', 'dwarven', 'guess'),
                   ('provenance', 'state', 'lived_in', 'stated', 'x')]
        rooms, _ = self.run_plan({1: room()}, {1: reading(guessed, ground=('x', 'guess'))})
        self.assertEqual(rooms, {})


class Shipped(unittest.TestCase):
    def test_vocabulary(self):
        with open(LAYER, encoding='utf-8') as f:
            rooms = json.load(f)['rooms']
        self.assertTrue(rooms)
        allowed = {'walls': rm.WALLS, 'floor': rm.FLOORS, 'culture': rm.CULTURES, 'state': rm.STATES,
                   'family': ('natural', 'worked'), 'tone': tuple(k for k, _ in rm.TONES), 'roof': rm.ROOFS,
                   'roof_stone': rm.ROOF_STONES}
        for key, entry in rooms.items():
            self.assertEqual(set(entry), {'materials'}, key)
            m = entry['materials']
            self.assertLessEqual(set(m), set(allowed) | {'how', 'evidence', 'rug', 'floor_look'}, key)
            if 'rug' in m:
                self.assertEqual(m['floor'], 'carpet', key)
            for field, kinds in allowed.items():
                if field in m:
                    self.assertIn(m[field], kinds, key)
            self.assertEqual(m.get('family'), rm.STONE_WALLS.get(m.get('walls')), key)
            self.assertEqual(set(m['how']), set(m) & {'walls', 'floor', 'culture', 'state', 'roof'}, key)
            self.assertNotIn('guess', m['how'].values(), key)
            self.assertTrue(m['evidence'].startswith(rm.EVIDENCE), key)


class Roofs(unittest.TestCase):
    """ARCH.26: what a roofed room's ceiling is built of, worked out here (RoomCeiling walked the building and the area
    at run time until then): its own words about the roof first, then its reading's, then its words about the building
    or walls of wood, then the rooms of its building by nearness, then its area's lean; the seam keeps a name's last
    word from joining the description's first."""
    def setUp(self):
        self.saved = rm.rr.text_hash
        rm.rr.text_hash = lambda mm, i: 'h'

    def tearDown(self):
        rm.rr.text_hash = self.saved

    def test_seam(self):
        words = rm.room_words()
        self.assertEqual(rm.roof_score(rm.joined_words(room(name='Grey Stone', desc='Walls of rough plaster.')), words), 0)
        self.assertEqual(rm.roof_score(rm.joined_words(room(name='A Room', desc='The stone walls are bare.')), words), 1)

    def test_roof_plan(self):
        mm = {
            40: room(desc='The cold stone walls are bare.'),
            41: room(exits=[42], desc='A plain room with a table.'),
            42: room(exits=[41], desc='A vaulted ceiling arches over the chapel.'),
            43: room(desc='A small hut of mud and reeds.'),
            44: room(area='Stoneland', desc='A plain room with a table.'),
            49: room(desc='A plain room with a table.'),
            50: room(desc='Smoke-blackened beams run along the low ceiling.'),
            51: room(exits=[52], desc='A plain room.'),
            52: room(exits=[51], desc='A vaulted hall.'),
            60: room(terrain='CAVERN', desc='A vaulted cavern.'),
            61: room(desc='Rafters hold up the vaulted roof.'),
        }
        for k in range(4):
            mm[45 + k] = room(area='Stoneland', desc='Stone walls rise round a cold hearth.')
        current = {51: reading()}
        walls = {51: ('timber', 'stated', '"of logs"', '')}
        roofs = rm.roof_plan(mm, current, walls)
        self.assertEqual(roofs[40][:2], ('stone', 'implied'))
        self.assertEqual(roofs[41][:2], ('stone', 'building'))
        self.assertEqual(roofs[42][:2], ('stone', 'desc'))
        self.assertEqual(roofs[43][:2], ('timber', 'implied'))
        self.assertEqual(roofs[44][:2], ('stone', 'region'))
        self.assertNotIn(49, roofs)
        self.assertEqual(roofs[50][:2], ('timber', 'desc'))
        self.assertEqual(roofs[61][:2], ('timber', 'desc'))
        self.assertEqual(roofs[51][:2], ('timber', 'implied'))
        self.assertEqual(roofs[60][:2], ('stone', 'desc'))

    def test_roof_stone_named_overhead(self):
        mm = {
            1: room(desc='Two long columns run along the granite ceiling.'),
            2: room(desc='A bolt of lightning is carved into the granite roof.'),
            3: room(desc='A jet propels you up into the domed granite ceiling.'),
            4: room(name='A Vaulted Chamber of Stone'),
            5: room(desc='Four smooth granite walls, a squat ceiling and a grooved floor.'),
            6: room(desc='A vaulted ceiling arches over the chapel.'),
        }
        roofs = rm.roof_plan(mm, {}, {})
        self.assertEqual({k: roofs[k][:2] for k in mm}, {
            1: ('stone', 'named'), 2: ('stone', 'named'), 3: ('stone', 'named'), 4: ('stone', 'named'),
            5: ('stone', 'desc'), 6: ('stone', 'desc')})

    def test_roof_stone_said_overhead_without_a_stone_noun(self):
        mm = {
            1: room(desc='The ceiling and walls of this room are covered in a shimmering white stone of unknown origin.'),
            2: room(desc='A huge piece of slate forms the ceiling.'),
            3: room(desc='A very narrow path runs beneath an overhanging mass of stone.'),
            4: room(desc='The ceiling is delicately decorated with floral patterns sculpted into the rock.'),
            5: room(desc='The ceiling is made of another massive sheet of black slate.'),
            6: room(desc='The roof and walls are made out of stone.'),
            7: room(desc='Rough grey rock form the walls, floor, and ceiling of this natural cavern.'),
            8: room(desc='The stone mass of a cliff above it provides a natural roof.'),
            9: room(desc='Four slender pillars keep a black sheet of slate, used as the ceiling, in its place.'),
        }
        roofs = rm.roof_plan(mm, {}, {})
        self.assertEqual({k: roofs.get(k, ('', ''))[:2] for k in mm}, {k: ('stone', 'named') for k in mm})

    def test_roof_stone_not_overhead(self):
        mm = {
            1: room(desc='A vast natural cavern has formed here with a tall ceiling supported by thick columns of pure granite.'),
            2: room(desc='Looking upward, however, notably absent is the close granite roof that covered this passage.'),
            3: room(desc='The stone roof has been decimated by time.'),
            4: room(desc='The spikes reach both the floor and the ceiling, forming fantastic columns of granite.'),
            5: room(desc='The roof that once was made of stone lies shattered on the floor.'),
            6: room(desc='Smoke rises from a chimney in the middle of a dark slate roof.'),
            7: room(desc='The ceiling is far lower than the hall and is made of oak instead of stone.'),
            8: room(desc='From the floor all the way to the roof, carved out of stone, human figures reach out.'),
            9: room(desc='Stalactites hang from the ceiling like thousands of stone spikes.'),
            10: room(desc='The ceiling is high and the walls are stone.'),
            11: room(desc='A canopy of branches and leaves forms a ceiling as dark as stone.'),
        }
        roofs = rm.roof_plan(mm, {}, {})
        self.assertEqual([k for k in mm if roofs.get(k, ('', ''))[1] == 'named'], [])

    def test_roof_stone_slate_overhead(self):
        mm = {
            1: room(desc='The pillars come to an end at the ceiling, adding support to the large sheet of black slate.'),
            2: room(desc='The ceiling is made of another massive sheet of black slate, similar to the material used for the floor.'),
            3: room(desc='A huge piece of slate forms the ceiling.'),
            4: room(desc='Four slender pillars keep a black sheet of slate, used as the ceiling, in its place.'),
            5: room(desc='The ceiling and walls of this room are covered in a shimmering white stone of unknown origin.'),
            6: room(desc='Large hand blown glass chandeliers hang along the granite ceiling.'),
            7: room(desc='In a dark chamber, a huge piece of slate forms the ceiling.'),
            8: room(desc='Large slabs of slate have fallen from the ceiling, forming jagged piles.'),
        }
        rooms, _ = rm.plan(mm, {'k:%d' % i: i for i in mm}, {})
        def stone_of(i):
            return rooms.get('k:%d' % i, {}).get('materials', {}).get('roof_stone')
        def basis_of(i):
            return rooms.get('k:%d' % i, {}).get('materials', {}).get('how', {}).get('roof')
        self.assertEqual({k: (basis_of(k), stone_of(k)) for k in mm}, {
            1: ('named', 'dark_slate'),
            2: ('named', 'dark_slate'),
            3: ('named', 'slate'),
            4: ('named', 'dark_slate'),
            5: ('named', None),
            6: ('named', None),
            7: ('named', 'slate'),
            8: (None, None),
        })

    def test_roof_stone_valid_materials(self):
        from bake.layout_py import overlay_check
        for stone in ('slate', 'dark_slate'):
            self.assertTrue(overlay_check.valid_materials({'roof': 'stone', 'roof_stone': stone, 'how': {'roof': 'named'}}))
        self.assertFalse(overlay_check.valid_materials({'roof': 'stone', 'roof_stone': 'obsidian', 'how': {'roof': 'named'}}))

    def test_reading_row(self):
        mm = {1: room(desc='A plain room.')}
        current = {1: reading(features=[('built', 'roof', 'thatch', 'stated', 'thick thatch roofing')])}
        self.assertEqual(rm.roof_plan(mm, current, {})[1][:2], ('timber', 'stated'))


if __name__ == '__main__':
    unittest.main()
