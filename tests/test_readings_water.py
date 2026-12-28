"""Water flow and waterfall rules on fixtures, schema and provenance on shipped entries."""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_water as rw  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_water.json')


def river(length, terrain='WATER', flow_from=None):
    """Rooms 0..length-1 of `terrain` in a row west to east, joined by east and west exits; a FLOW exit east out of
    room `flow_from`."""
    mm = {}
    for i in range(length):
        exs = {}
        xf = {}
        if i + 1 < length:
            exs['e'] = [i + 1]
            xf['e'] = {'FLOW'} if i == flow_from else set()
        if i > 0:
            exs['w'] = [i - 1]
            xf['w'] = set()
        mm[i] = {'at': [i, 0, 0], 'terrain': terrain, 'exs': exs, 'xf': xf}
    return mm


def current(value, basis='stated', quote='words'):
    return {'features': [['water', 'current', value, basis, quote]]}


def paces(rooms):
    return {k: v['water_pace']['pace'] for k, v in rooms.items() if 'water_pace' in v}


def fall(quote, basis='stated'):
    return {'features': [['water', 'feature', 'waterfall', basis, quote]]}


def room(name, terrain='WATER', at=(0, 0, 0), exs=None, xf=None):
    return {'name': name, 'terrain': terrain, 'at': list(at), 'exs': exs or {}, 'xf': xf or {}}


class Rules(unittest.TestCase):
    def test_fast_and_slow(self):
        mm = river(9)
        keys = {i: 'k%d' % i for i in mm}
        rooms, _ = rw.plan(mm, keys, {'k0': current('fast'), 'k8': current('slow')}, {})
        p = paces(rooms)
        self.assertEqual(p['k0'], 1.4)
        self.assertEqual(p['k8'], 0.6)
        self.assertGreater(p['k1'], p['k2'])
        self.assertGreater(p['k2'], 1.0)
        self.assertNotIn('k3', p)
        self.assertLess(p['k7'], p['k6'])

    def test_only_the_way_the_words_say(self):
        mm = river(5, 'RAPIDS')
        keys = {i: 'k%d' % i for i in mm}
        rooms, _ = rw.plan(mm, keys, {'k0': current('fast')}, {})
        self.assertEqual(rooms, {}, 'rapids read fast stay at their own 1.8')
        mm = river(5, 'SHALLOW')
        rooms, _ = rw.plan(mm, keys, {'k0': current('slow')}, {})
        self.assertEqual(rooms, {}, 'shallows read slow stay at their own 0.55')

    def test_quoted_only_context_nudges(self):
        mm = river(5)
        keys = {i: 'k%d' % i for i in mm}
        rooms, report = rw.plan(mm, keys, {'k0': current('still', 'guess'), 'k4': current('still', 'context')}, {})
        p = paces(rooms)
        self.assertNotIn('k0', p)
        self.assertAlmostEqual(p['k4'], 1.0 + (0.15 - 1.0) * rw.NUDGE, places=2)
        self.assertNotIn('k3', p, 'a context row spreads to no neighbour')

    def test_flow_kept_slow_and_no_direction(self):
        mm = river(3, flow_from=1)
        keys = {i: 'k%d' % i for i in mm}
        rooms, report = rw.plan(mm, keys, {'k1': current('still')}, {})
        self.assertEqual(paces(rooms)['k1'], rw.FLOW_FLOOR)
        for entry in rooms.values():
            self.assertEqual(set(entry), {'water_pace'}, 'the layer sets a pace, never a way to run')
            self.assertEqual(set(entry['water_pace']), {'pace', 'origin', 'evidence'})

    def test_land_and_hand(self):
        mm = river(3)
        mm[0]['terrain'] = 'ROAD'
        keys = {i: 'k%d' % i for i in mm}
        rooms, report = rw.plan(mm, keys, {'k0': current('fast'), 'k2': current('torrent')}, {'k2': 'readings.json'})
        self.assertNotIn('k0', rooms)
        self.assertNotIn('k2', rooms)
        self.assertEqual(report['rows']['a current read on land (a stream beside it): not used'], 1)
        self.assertEqual(report['rows']['a hand layer sets the pace: the hand wins'], 1)


class Falls(unittest.TestCase):
    def plan(self, mm, readings, hand_falls=None):
        keys = {i: 'k%d' % i for i in mm}
        rooms, report = rw.plan(mm, keys, readings, {}, hand_falls or {})
        return {k: v['waterfall'] for k, v in rooms.items() if 'waterfall' in v}, report

    def test_words_name_the_side(self):
        mm = {0: room('A Small Pool', 'SHALLOW', exs={'e': [1]}), 1: room('River', at=(1, 0, 0), exs={'w': [0]})}
        falls, _ = self.plan(mm, {'k0': fall('cascades down a waterfall to the west')})
        self.assertEqual(falls['k0']['side'], 'west')
        self.assertEqual(falls['k0']['partner'], 'across')
        self.assertEqual(falls['k0']['basis'], 'words')

    def test_between_storeys(self):
        mm = {0: room('Top of the Falls', exs={'d': [1], 'e': [2]}), 1: room('Pool', at=(0, 0, -1), exs={'u': [0]}),
              2: room('River', at=(1, 0, 0), exs={'w': [0]})}
        falls, _ = self.plan(mm, {'k0': fall('hurls itself over the cliff\'s edge')})
        self.assertEqual((falls['k0']['partner'], falls['k0']['side'], falls['k0']['role']), ('down', 'west', 'top'))
        mm = {0: room('Below a Waterfall', 'MOUNTAINS', exs={'u': [1]}), 1: room('Ledge', 'MOUNTAINS', at=(0, 0, 1), exs={'d': [0]})}
        falls, report = self.plan(mm, {'k0': fall('Below a Waterfall')})
        self.assertEqual(falls, {})
        self.assertEqual(report['waterfalls (Y.15)']['rows']['a fall between storeys with no side to hang it at: not placed'], 1)

    def test_flow_and_drop(self):
        mm = {0: room('The Falls', exs={'e': [1]}, xf={'e': {'FLOW'}}), 1: room('River', at=(1, 0, 0), exs={'w': [0]})}
        falls, _ = self.plan(mm, {'k0': fall('Tumbling over the falls')})
        self.assertEqual((falls['k0']['side'], falls['k0']['basis']), ('east', 'flow'))
        mm = {0: room('Bend in a River', exs={'e': [1], 'w': [2]}), 1: room('River', at=(1, 0, 0)), 2: room('River', at=(-1, 0, 0))}
        falls, _ = self.plan(mm, {'k0': fall('creating a tiny waterfall')})
        self.assertEqual((falls['k0']['side'], falls['k0']['basis'], falls['k0']['role']), ('', 'drop', ''))

    def test_heard_guess_and_hand(self):
        mm = {0: room('Underground Beach', 'CAVERN')}
        falls, report = self.plan(mm, {'k0': fall('roar of a waterfall can be heard')})
        self.assertEqual(falls, {})
        falls, _ = self.plan(mm, {'k0': fall('a waterfall', 'guess')})
        self.assertEqual(falls, {}, 'only quoted rows place a waterfall')
        falls, report = self.plan(mm, {'k0': fall('a waterfall')}, {'k0': 'readings.json'})
        self.assertEqual(falls, {})
        self.assertEqual(report['waterfalls (Y.15)']['rows']['a hand layer sets the waterfall: the hand wins'], 1)

    def test_a_dry_riverbed_has_no_falling_water(self):
        mm = {0: room('Frozen Waterfall', 'CAVERN')}
        dry = {'features': [['water', 'kind', 'dry riverbed', 'stated', 'follows an old riverbed'], ['water', 'feature', 'waterfall', 'stated', 'a waterfall']]}
        falls, report = self.plan(mm, {'k0': dry})
        self.assertEqual(falls, {})
        self.assertEqual(report['waterfalls (Y.15)']['rows']['its water is dry or frozen by the reading: no falling water'], 1)
        unwet = {'features': [['water', 'kind', 'stream', 'stated', 'a dry stream'], ['water', 'wet', False, 'stated', 'a dry stream'], ['water', 'feature', 'waterfall', 'stated', 'the remains of a waterfall']]}
        falls, report = self.plan(mm, {'k0': unwet})
        self.assertEqual(falls, {})
        self.assertEqual(report['waterfalls (Y.15)']['rows']['its water is dry or frozen by the reading: no falling water'], 1)
        wet = {'features': [['water', 'kind', 'river', 'stated', 'a river'], ['water', 'feature', 'waterfall', 'stated', 'a waterfall']]}
        falls, _ = self.plan(mm, {'k0': wet})
        self.assertIn('k0', falls)


DRY_ROOMS = {1: dict(room('A Peninsula', 'SHALLOW'), desc='You see a grassy\npeninsula, in the river.'), 2: dict(room('A Field', 'FIELD'), desc='Grass.')}
DRY_KEYS = {1: 'k1', 2: 'k2'}


class Dry(unittest.TestCase):
    def dry(self, stated, hand=()):
        return rw.dry_rooms(DRY_ROOMS, DRY_KEYS, stated, hand)

    def test_a_quoted_room_of_water_is_dry_and_loses_its_current(self):
        dry = self.dry({'k1': {'ground': 'land', 'quote': 'a grassy peninsula'}})
        self.assertEqual((dry['k1']['ground'], dry['k1']['origin']), ('land', 'reading'))
        rooms = rw.lay_dry({'k1': {'water_pace': {'pace': 1.0}}, 'k3': {'water_pace': {'pace': 2.0}}}, dry)
        self.assertEqual(rooms, {'k1': {'water_dry': dry['k1']}, 'k3': {'water_pace': {'pace': 2.0}}})
        self.assertEqual(rw.lay_dry(rooms, {}), {'k3': {'water_pace': {'pace': 2.0}}}, 'a room no longer read as dry leaves the layer')

    def test_the_hand_answers_over_the_reading(self):
        self.assertEqual(self.dry({'k1': {'ground': 'land', 'quote': 'a grassy peninsula'}}, {'k1': 'readings.json'}), {})

    def test_a_false_quote_a_land_room_and_a_stranger_stop_the_tool(self):
        for stated in ({'k1': {'ground': 'land', 'quote': 'a dry bed'}}, {'k1': {'ground': 'land'}}, {'k2': {'ground': 'land', 'quote': 'Grass.'}},
                       {'k9': {'ground': 'land', 'quote': 'Grass.'}}, {'k1': {'ground': 'water', 'quote': 'a grassy peninsula'}}):
            with self.assertRaises(ValueError):
                self.dry(stated)


class Shipped(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(LAYER, encoding='utf-8') as f:
            cls.rooms = json.load(f)['rooms']

    def test_layer_holds(self):
        self.assertTrue(self.rooms)
        falls = 0
        for key, entry in self.rooms.items():
            self.assertTrue(set(entry) <= {'water_pace', 'waterfall', 'water_dry'} and entry, key)
            self.assertFalse({'water_pace', 'water_dry'} <= set(entry), key)
            if 'waterfall' in entry:
                falls += 1
                w = entry['waterfall']
                self.assertEqual(set(w), {'side', 'partner', 'role', 'basis', 'origin', 'evidence'}, key)
                self.assertIn(w['side'], ('', 'west', 'north', 'east', 'south'), key)
                self.assertIn(w['partner'], ('across', 'down', 'up'), key)
                self.assertTrue(w['partner'] == 'across' or w['side'], key)
                self.assertTrue(w['evidence'].startswith('reading (tools/readings_water.py, Y.15): waterfall ('), key)
            if 'water_pace' not in entry:
                continue
            wp = entry['water_pace']
            self.assertTrue(0.0 <= wp['pace'] <= 4.0, key)
            self.assertEqual(wp['origin'], 'reading', key)
            self.assertTrue(wp['evidence'].startswith('reading (tools/readings_water.py, Y.9): '), key)
        self.assertGreater(falls, 0)


if __name__ == '__main__':
    unittest.main()
