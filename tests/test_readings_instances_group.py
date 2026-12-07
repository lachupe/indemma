"""The instances group reading's rules (tools/readings_instances_group.py, FEAT.224 R1b): quotes are held to the named
room's own words, the map's HIDDEN wins except on a nameless door the reader calls plain, a cave mouth never stands in
open ground, and the geometry counts exits the grid cannot draw and rooms on other rooms' cells. A made-up place."""
# reads: world
import collections
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'tools'))

import readings_instances_group as rg  # noqa: E402


def room(name, at, exs, desc='', terrain='INDOORS'):
    return {'name': name, 'desc': desc, 'terrain': terrain, 'at': at, 'exs': exs, 'xf': {d: set() for d in exs},
            'door': {}, 'dflags': {}}


class FakeMap:
    def __init__(self, mm):
        self.mm = mm
        self.cells = collections.defaultdict(set)
        for i, r in mm.items():
            self.cells[tuple(r['at'])].add(i)
        self.shown = {}


GROUP = {'id': 'space:x', 'name': 'X', 'geometry': {}, 'members': [
    {'key': 'k2', 'name': 'Small Hut', 'text': 'A low hut of mud and wattle.'}],
    'rims': [{'key': 'k1', 'name': 'Glen', 'text': 'South, below a tall and steep hillside, a small hut is built.'}]}


def way(name, door='', hidden=True):
    return {'way': name, 'rim_id': 1, 'member_id': 2, 'side': 's', 'dir': 'both', 'door': door,
            'flags': ['DOOR', 'HIDDEN'] if hidden else ['DOOR'], 'hidden': hidden}


def answer(way_value, quote='a small hut is built'):
    return {'answers': {
        'type': {'value': {'type': 'hut', 'variant': '', 'culture': 'mannish', 'state': 'worn'}, 'conf': 0.9,
                 'quotes': {'k1': quote}},
        'sites': {'value': [{'site': 1, 'type': 'hut', 'recipe': 'building', 'ways': ['w'], 'rooms': ['k2']}],
                  'conf': 0.9, 'quotes': {'k1': 'a small hut is built'}},
        'parts': {'value': [{'part': 'building', 'rooms': ['k2'], 'site': 1}], 'conf': 0.7, 'quotes': {}},
        'way:w': {'value': way_value, 'conf': 0.9, 'quotes': {'k1': 'below a tall and steep hillside'}},
        'show': {'value': {'show': 'instance', 'reasons': ['indoors', 'nonsense']}, 'conf': 0.7,
                 'quotes': {'k2': 'a low hut'}},
        'site_land': {'value': [{'site': 1, 'behind': 'hillside', 'approach': 'path', 'ground': 'level_clearing',
                                 'enclosure': 'none', 'tree': '', 'words': 'a glen'}],
                      'conf': 0.9, 'quotes': {'k1': 'steep hillside'}}},
        'relations': [['k1', 'below', 'k2', 0.7, 'a small hut is built'], ['k1', 'inside', 'k2', 0.7, '']],
        'unknown': []}


DOOR = {'kind': 'house_door', 'set_into': 'building', 'door': 'leaf', 'leaf': 'wood', 'frame': 'timber', 'size': 'door',
        'closed_side': False, 'site': 1}


class GroupCheckTest(unittest.TestCase):
    def test_quote_from_another_room_lowers_the_confidence(self):
        row, problems = rg.check_group(GROUP, [way('w')], answer(DOOR, quote='a low hut of mud'))
        self.assertEqual(row['conf'], 0.2)
        self.assertTrue(any(p.startswith('type: quote') for p in problems))

    def test_nameless_hidden_door_read_as_plain_is_a_door(self):
        row, _ = rg.check_group(GROUP, [way('w')], answer(DOOR))
        self.assertEqual(row['entrances'][0]['door'], 'leaf')
        self.assertTrue(row['entrances'][0]['map_hidden'])

    def test_named_hidden_door_stays_hidden(self):
        row, _ = rg.check_group(GROUP, [way('w', door='looserocks')], answer(DOOR))
        self.assertEqual(row['entrances'][0]['door'], 'hidden')

    def test_cave_mouth_in_open_ground_is_a_doubt_not_a_deletion(self):
        bad = dict(DOOR, kind='cave_mouth', set_into='open')
        row, problems = rg.check_group(GROUP, [way('w')], answer(bad))
        self.assertEqual(row['entrances'][0]['kind'], 'cave_mouth')
        self.assertTrue(any('cave mouth' in p for p in row['entrances'][0]['doubt']))
        self.assertIn('way:w', row['doubt_on'])

    def test_off_list_reasons_and_relations_are_kept_with_a_doubt(self):
        row, problems = rg.check_group(GROUP, [way('w')], answer(DOOR))
        self.assertEqual(row['reasons'], ['indoors'])
        self.assertEqual(row['raw']['show']['reasons'], ['nonsense'])
        self.assertEqual([r['rel'] for r in row['relations']], ['below', 'inside'])
        self.assertTrue(row['relations'][1]['off_list'])
        self.assertTrue(any(p.startswith('relations:') for p in problems))
        self.assertEqual(row['sites'][0]['rooms'], ['k2'])


class KeepEverythingTest(unittest.TestCase):
    """Fable gri-3b 3.3-3.9: the checker never drops a way, site, part, reason or relation for one off-list word."""

    def test_an_off_list_way_keeps_its_valid_fields(self):
        row, problems = rg.check_group(GROUP, [way('w')], answer(dict(DOOR, kind='portcullis', leaf='oak')))
        e = row['entrances'][0]
        self.assertEqual((e['kind'], e['leaf']), ('', ''))
        self.assertEqual(e['raw'], {'kind': 'portcullis', 'leaf': 'oak'})
        self.assertEqual((e['set_into'], e['frame'], e['size'], e['closed_side']), ('building', 'timber', 'door', False))
        self.assertEqual(len(e['doubt']), 2)
        self.assertEqual(e['quotes'], {'k1': 'below a tall and steep hillside'})
        self.assertEqual((e['conf_raw'], e['read_door']), (0.9, 'leaf'))

    def test_an_off_list_site_stays_as_other(self):
        a = answer(DOOR)
        a['answers']['sites']['value'].append({'site': 2, 'type': 'palace', 'recipe': 'castle', 'ways': [], 'rooms': ['k2']})
        a['answers']['parts']['value'].append({'part': 'platform', 'rooms': ['k2'], 'site': 1})
        row, problems = rg.check_group(GROUP, [way('w')], a)
        self.assertEqual([(s['type'], s['recipe']) for s in row['sites']], [('hut', 'building'), ('other', '')])
        self.assertEqual(row['sites'][1]['raw'], {'type': 'palace', 'recipe': 'castle'})
        self.assertEqual(row['parts'][1], {'part': 'other', 'rooms': ['k2'], 'site': 1, 'raw': {'part': 'platform'}})
        self.assertIn('sites', row['doubt_on'])
        self.assertIn('parts', row['doubt_on'])

    def test_raw_type_words_and_evidence(self):
        a = answer(dict(DOOR, words='a square wooden door under a thatched porch', seen=['porch', 'thatch']))
        a['answers']['type']['value'].update(variant='hovel', culture='gondor', words='a low hut', seen='hut')
        a['answers']['site_land']['value'][0]['words'] = ' '.join(['word'] * 60)
        row, problems = rg.check_group(GROUP, [way('w')], a)
        self.assertEqual(row['raw']['type'], {'variant': 'hovel', 'culture': 'gondor'})
        self.assertEqual((row['variant'], row['culture'], row['words'], row['seen']), ('', '', 'a low hut', ['hut']))
        self.assertEqual(sum(p.startswith('type:') for p in problems), 2)
        self.assertEqual(row['entrances'][0]['seen'], ['porch', 'thatch'])
        self.assertEqual(row['evidence']['type']['quotes'], {'k1': 'a small hut is built'})
        self.assertEqual(row['evidence']['site_land']['conf_raw'], 0.9)
        self.assertEqual(len(row['site_land'][0]['words'].split()), 60, 'site_land words are not clipped')

    def test_a_way_with_no_answer_is_still_a_row(self):
        a = answer(DOOR)
        del a['answers']['way:w']
        a['unknown'] = ['way:w']
        row, problems = rg.check_group(GROUP, [way('w')], a)
        self.assertEqual(len(row['entrances']), 1)
        self.assertEqual((row['entrances'][0]['answered'], row['entrances'][0]['door']), (False, 'hidden'))
        self.assertTrue(row['entrances'][0]['unknown'])


class Gri3Test(unittest.TestCase):
    def test_culvert_in_a_bank_and_its_frame(self):
        row, problems = rg.check_group(GROUP, [way('w')], answer(dict(DOOR, kind='culvert', set_into='bank',
                                                                       frame='earth')))
        self.assertEqual([p for p in problems if p.startswith('way:')], [])
        self.assertEqual((row['entrances'][0]['kind'], row['entrances'][0]['frame']), ('culvert', 'earth'))

    def test_one_way_kinds_and_ruin_are_gone(self):
        _, problems = rg.check_group(GROUP, [way('w')], answer(dict(DOOR, kind='outflow')))
        self.assertTrue(any("kind 'outflow' off the list" in p for p in problems))
        bad = answer(DOOR)
        bad['answers']['type']['value']['type'] = 'ruin'
        row, problems = rg.check_group(GROUP, [way('w')], bad)
        self.assertEqual(row['type'], 'other')

    def test_site_land_fields_off_the_list_are_unknown(self):
        a = answer(DOOR)
        a['answers']['site_land']['value'][0]['behind'] = 'cliff'
        row, problems = rg.check_group(GROUP, [way('w')], a)
        self.assertEqual(row['site_land'][0]['behind'], 'unknown')
        self.assertEqual(row['site_land'][0]['approach'], 'path')
        self.assertTrue(any('behind' in p for p in problems))

    def test_site_land_quote_from_an_around_room(self):
        g = dict(GROUP, around=[{'key': 'k3', 'name': 'Hillside', 'text': 'A grey cliff towers to the south.'}])
        a = answer(DOOR)
        a['answers']['site_land']['quotes'] = {'k3': 'a grey cliff towers'}
        row, problems = rg.check_group(g, [way('w')], a)
        self.assertEqual(row['site_land_conf'], 0.9)

    def test_around_takes_the_rooms_beside_the_rim_first(self):
        mm = {1: room('Glen', [0, 0, 0], {'n': [2], 'e': [3], 'w': [4], 's': [5]}, terrain='FIELD'),
              2: room('Hut', [0, 1, 0], {'s': [1]}),
              3: room('East Glen', [1, 0, 0], {'w': [1]}, terrain='FIELD'),
              4: room('West Glen', [-1, 0, 0], {'e': [1]}, terrain='FIELD'),
              5: room('Road', [0, -1, 0], {'n': [1]}, terrain='ROAD')}
        m = FakeMap(mm)
        m.key = lambda i: 'k%d' % i
        ways = [{'rim_id': 1, 'member_id': 2, 'side': 'n'}]
        got = rg.around({1: {}}, ways, {2}, m)
        self.assertEqual([r['key'] for r in got], ['k3', 'k4', 'k5'])
        self.assertEqual(got[0]['beside'], 'k1')


class GeometryTest(unittest.TestCase):
    def test_odd_exits_and_overlaps(self):
        mm = {1: room('Glen', [0, 0, 0], {'n': [2]}, terrain='FIELD'),
              2: room('Hut', [0, 1, 0], {'s': [1], 'e': [3]}),
              3: room('Back Room', [5, 9, 0], {'w': [2]}),       # east of the hut, drawn far away: odd both ways
              4: room('Street', [5, 9, 0], {})}                 # another room on the back room's cell
        m = FakeMap(mm)
        ways = [{'rim_id': 1, 'member_id': 2, 'side': 'n'}]
        g = rg.geometry({2, 3}, ways, m)
        self.assertEqual(g['odd_exits'], 2)
        self.assertEqual(g['overlaps'], 1)
        self.assertEqual(g['rooms'], 2)
        self.assertEqual(g['free'], '1 of 1')


if __name__ == '__main__':
    unittest.main()
