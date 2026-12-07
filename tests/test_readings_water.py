"""tools/readings_water.py (TODO Y.9, Y.15): the readings' water current as each room's base pace, and where their
waterfalls stand, the shipped layer data/overlays/readings_water.json.

Synthetic rooms pin the rules: a quoted current sets the pace only the way its words say, a context row only nudges,
a reading spreads to the unread water two rooms off and fades, a FLOW room never goes below slow, a land room's reading
is not used, a hand layer's pace wins and no entry carries a direction. The shipped layer is pinned on rooms by key: a
stream that rushes by runs fast, one that flows lazily runs slow.

The waterfalls: a quote's compass word names the side; a top with a down exit (a foot with an up one) falls between
storeys at the side across from its one way along the water; a FLOW exit names the side of a fall out of it (or into
a foot); a room that says neither leaves the side to the drawn drop; a quote that only hears the water and a fall
between storeys with no side place nothing; a hand's waterfall wins. Shipped: the Top of the Falls falls down its down
exit, the Falls of Nimrodel over their FLOW side, and every entry carries its provenance.
"""
# reads: world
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
        # Spread along the water and fading: one room off more than two, three off nothing.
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
        # The top: down to its foot, the water coming from the east, so it falls at the west side.
        mm = {0: room('Top of the Falls', exs={'d': [1], 'e': [2]}), 1: room('Pool', at=(0, 0, -1), exs={'u': [0]}),
              2: room('River', at=(1, 0, 0), exs={'w': [0]})}
        falls, _ = self.plan(mm, {'k0': fall('hurls itself over the cliff\'s edge')})
        self.assertEqual((falls['k0']['partner'], falls['k0']['side'], falls['k0']['role']), ('down', 'west', 'top'))
        # A foot with an up exit and no way along the water: no side, nothing placed.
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


class Shipped(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(LAYER, encoding='utf-8') as f:
            cls.rooms = json.load(f)['rooms']

    def pace(self, key):
        return self.rooms[key]['water_pace']['pace']

    def test_by_key(self):
        # "The water rushes by quickly", "The swift stream makes its way": fast.
        self.assertGreaterEqual(self.pace('mume:16363595'), 1.3)
        self.assertGreaterEqual(self.pace('mume:13472944'), 1.3)
        # "waters flow lazily along", "the current sluggish": slow.
        self.assertLessEqual(self.pace('mume:10552612'), 0.8)
        self.assertLessEqual(self.pace('mume:10995329'), 0.8)

    def test_falls_by_key(self):
        # "Top of the Falls": "hurls itself over the cliff's edge", down its down exit.
        top = self.rooms['mume:14707649']['waterfall']
        self.assertEqual((top['partner'], top['role']), ('down', 'top'))
        # "The Falls of Nimrodel": "Tumbling over the falls", over their FLOW side, east.
        self.assertEqual(self.rooms['mume:1990921']['waterfall']['side'], 'east')

    def test_layer_holds(self):
        self.assertGreater(len(self.rooms), 1000)
        falls = 0
        for key, entry in self.rooms.items():
            self.assertTrue(set(entry) <= {'water_pace', 'waterfall'} and entry, key)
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
        self.assertGreater(falls, 100)


if __name__ == '__main__':
    unittest.main()
