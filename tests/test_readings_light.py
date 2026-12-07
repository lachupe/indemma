"""tools/readings_light.py (TODO Y.5, steps 1 to 3): the readings' daylight filters, light sources and tints as the
shipped layer data/overlays/readings_light.json.

Synthetic rooms pin the look's kinds (a filter is written, a source or a glow waits), the open-sky guard, a region's
own gloom winning, a place of one room dropped, the place's commonest quality and the rim at half; the shipped layer is
checked for what it may hold: gloom at most 0.3, saturation within 0.12-0.22, a note on every room. Step 2: a
source's lamp kind, the DARK guard (a DARK room's lamp only where its own words name the source, and written dark),
a tint's palette nudge never darker than the region's, no lift in a DARK room, the saturation stepped from the region's.
Step 3: a DARK room's fixed light written (someone's campfire and DARK_NOT_LIT's rooms not), the cool tints, muted.
"""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_light as rl  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_light.json')


def room(exits, terrain='FOREST', area='wood', sun='', light='', words=''):
    flags = {'sundeath': sun}
    if light:
        flags['light'] = light
    return {'terrain': terrain, 'area': area, 'flags': flags, 'exs': {'n': exits}, 'name': 'A Room', 'desc': words,
            'contents': ''}


def reading(look=None, sky='open', basis='stated'):
    r = {'text_hash': 'h', 'verdicts': {'sky': [sky, 'stated']}, 'features': []}
    if look is not None:
        r['features'].append(['light', 'look', look, basis, 'the quote'])
    return r


class Plan(unittest.TestCase):
    def setUp(self):
        self.saved = rl.rr.text_hash
        rl.rr.text_hash = lambda mm, i: 'h'

    def tearDown(self):
        rl.rr.text_hash = self.saved

    def run_plan(self, mm, readings, gloomy=(), area_region=None, looks=None):
        index = {'k:%d' % i: i for i in mm}
        return rl.plan(mm, index, {'k:%d' % i: r for i, r in readings.items()}, set(gloomy), area_region or {},
                       looks or {})

    def test_place_and_rim(self):
        mm = {1: room([2, 3]), 2: room([1]), 3: room([1])}
        rooms, report = self.run_plan(mm, {1: reading({'quality': 'gloomy'}), 2: reading({'quality': 'gloomy'}),
                                            3: reading()})
        self.assertEqual(rooms['k:1']['gloom'], 0.30)
        # The region's saturation (ordinary country's 0.2 here) a step lower, not the factor itself.
        self.assertEqual(rooms['k:1']['saturation'], 0.184)
        self.assertEqual(rooms['k:3']['gloom'], 0.15)
        self.assertNotIn('saturation', rooms['k:3'])

    def test_saturation_from_the_region(self):
        mm = {1: room([2], area='old'), 2: room([1], area='old')}
        rooms, _ = self.run_plan(mm, {1: reading({'quality': 'dim'}), 2: reading({'quality': 'dim'})},
                                 area_region={'old': 'oldforest'}, looks={'oldforest': ('a9a893', 0.13)})
        self.assertAlmostEqual(rooms['k:1']['saturation'], 0.1235, delta=0.001)
        rooms, _ = self.run_plan(mm, {1: reading({'quality': 'gloomy'}), 2: reading({'quality': 'gloomy'})},
                                 area_region={'old': 'oldforest'}, looks={'oldforest': ('a9a893', 0.12)})
        self.assertEqual(rooms['k:1']['saturation'], 0.12)

    def test_lamp_kinds(self):
        self.assertEqual(rl.lamp_kind('torches'), 'torch')
        self.assertEqual(rl.lamp_kind('fire'), 'fire')
        self.assertEqual(rl.lamp_kind('campfire'), 'campfire')
        self.assertEqual(rl.lamp_kind('hearth'), 'fire')
        self.assertEqual(rl.lamp_kind('lanterns'), 'lamp')
        self.assertEqual(rl.lamp_kind('glowing_fungus'), 'fungus')
        self.assertEqual(rl.lamp_kind('glowing_moss'), 'fungus')
        self.assertEqual(rl.lamp_kind('lava'), 'lava')
        for none in ('carried lights', 'moonlight', 'gems', 'ghostly torches', 'crystal lamp', "will-o'-the-wisp",
                     'glow from the west', 'mellyrn', ''):
            self.assertEqual(rl.lamp_kind(none), '', none)

    def test_a_lamp_and_where(self):
        mm = {1: room([])}
        rooms, report = self.run_plan(mm, {1: reading({'quality': 'dim', 'source': 'torches', 'from': 'north'})})
        self.assertEqual(rooms['k:1']['lamp']['kind'], 'torch')
        self.assertEqual(rooms['k:1']['lamp']['from'], 'north')
        self.assertNotIn('dark', rooms['k:1']['lamp'])
        self.assertEqual(report['lamps by kind'], {'torch': 1})
        rooms, _ = self.run_plan(mm, {1: reading({'quality': 'glowing', 'source': 'gems'})})
        self.assertNotIn('lamp', rooms.get('k:1', {}))

    def test_the_dark_guard(self):
        named = room([], terrain='CAVERN', light='DARK', words='A torch burns in an iron bracket.')
        silent = room([], terrain='CAVERN', light='DARK', words='Black rock all round.')
        look = {'quality': 'dim', 'source': 'torches'}
        rooms, _ = self.run_plan({1: named}, {1: reading(look, sky='under_rock')})
        self.assertEqual(rooms['k:1']['lamp'], {'kind': 'torch', 'dark': True,
                                                'evidence': 'stated "the quote" (torches)'})
        rooms, report = self.run_plan({1: silent}, {1: reading(look, sky='under_rock')})
        self.assertEqual(rooms, {})
        self.assertEqual(report['counts']['no lamp: DARK, the source not named in its words'], 1)
        rooms, _ = self.run_plan({1: named}, {1: reading(look, sky='under_rock', basis='implied')})
        self.assertEqual(rooms, {})
        # Not DARK: an implied source is enough.
        rooms, _ = self.run_plan({1: room([], terrain='CAVERN')}, {1: reading(look, sky='under_rock', basis='implied')})
        self.assertEqual(rooms['k:1']['lamp']['kind'], 'torch')

    def test_dark_fixed_lights_only(self):
        # Step 3: a DARK room's own named fire is written (and drawn); someone's campfire in its contents alone, or a
        # room of DARK_NOT_LIT (the light in the next room, carried, out), is not.
        look = {'quality': 'dim', 'source': 'campfire'}
        camp = room([], terrain='CAVERN', light='DARK', words='A low cave of black rock.')
        camp['contents'] = 'A small campfire burns here, its low flames giving off only a little light.'
        rooms, report = self.run_plan({1: camp}, {1: reading(look, sky='under_rock')})
        self.assertEqual(rooms, {})
        self.assertEqual(report['counts']["no lamp: DARK, no fixed light: a player's campfire"], 1)
        pit = room([], terrain='CAVERN', light='DARK', words='A fire pit has been dug in the centre.')
        pit['contents'] = camp['contents']
        rooms, _ = self.run_plan({1: pit}, {1: reading(look, sky='under_rock')})
        self.assertEqual(rooms['k:1']['lamp']['kind'], 'campfire')
        self.assertTrue(rooms['k:1']['lamp']['dark'])
        # Not DARK: step 2's lamp stays as built, campfire or not.
        lit = dict(camp, flags={'sundeath': ''})
        rooms, _ = self.run_plan({1: lit}, {1: reading(look, sky='under_rock')})
        self.assertEqual(rooms['k:1']['lamp']['kind'], 'campfire')
        key = next(iter(rl.DARK_NOT_LIT))
        named = room([], terrain='CAVERN', light='DARK', words='The light of torches comes from the west.')
        rooms, report = rl.plan({1: named}, {key: 1}, {key: reading({'quality': 'dim', 'source': 'torches'},
                                                                     sky='under_rock')}, set(), {}, {})
        self.assertEqual(rooms, {})
        self.assertEqual(sum(n for why, n in report['counts'].items() if why.startswith('no lamp: DARK, no fixed')), 1)
        for name, why in rl.DARK_NOT_LIT.values():
            self.assertRegex(why, r'^(elsewhere|carried|out|unlit|no light): "', name)

    def test_cool_tints(self):
        # Step 3: silver, white, blue, grey and pale, muted (COOL_SHARE), never darker; step 2's families win a room.
        self.assertEqual(rl.tint_family('silver', cool=True), 'silver')
        self.assertEqual(rl.tint_family('silver and blue', cool=True), 'silver')
        self.assertEqual(rl.tint_family('white-blue', cool=True), 'blue')
        self.assertEqual(rl.tint_family('ashen', cool=True), 'grey')
        self.assertEqual(rl.tint_family('sallow', cool=True), 'pale')
        self.assertEqual(rl.tint_family('rainbow', cool=True), '')
        mm = {1: room([], area='a'), 2: room([], area='a'), 3: room([], area='a', light='DARK')}
        r2 = reading({'quality': 'glowing', 'tint': 'blue'})
        r2['features'].append(['light', 'look', {'quality': 'glowing', 'tint': 'golden'}, 'stated', 'the gold'])
        rooms, report = self.run_plan(mm, {1: reading({'quality': 'dim', 'tint': 'silver'}), 2: r2,
                                           3: reading({'quality': 'dim', 'tint': 'pale'})},
                                      area_region={'a': 'r'}, looks={'r': ('b0ac98', 0.2)})
        self.assertEqual(rooms['k:1']['palette'], rl.nudged('b0ac98', rl.TINTS['silver'], 1.0, rl.COOL_SHARE))
        self.assertIn('a silver tint', rooms['k:1']['note'])
        self.assertIn('a golden tint', rooms['k:2']['note'])  # step 2's family first, as before
        self.assertIn('a pale tint', rooms['k:3']['note'])    # a tint, unlike a lift, is no daylight: DARK too
        self.assertEqual(report['palettes by tint'], {'silver': 1, 'golden': 1, 'pale': 1})
        for family in ('silver', 'white', 'blue', 'grey', 'pale'):
            for palette in ('b0ac98', '6f6d66', 'b9b291', '8d8a85'):
                tinted = rl.nudged(palette, rl.TINTS[family], 1.0, rl.COOL_SHARE)
                self.assertGreaterEqual(rl.luminance(rl.hex_rgb(tinted)) + 1e-3, rl.luminance(rl.hex_rgb(palette)),
                                        (family, palette))
                # Muted: each channel moves at most a little.
                self.assertLessEqual(max(abs(a - b) for a, b in zip(rl.hex_rgb(tinted), rl.hex_rgb(palette))), 0.06,
                                     (family, palette))

    def test_tints_never_darker(self):
        mm = {1: room([], area='a'), 2: room([], area='a', light='DARK')}
        rooms, report = self.run_plan(mm, {1: reading({'quality': 'glowing', 'tint': 'golden'}),
                                           2: reading({'quality': 'bright'})},
                                      area_region={'a': 'r'}, looks={'r': ('8d8a85', 0.13)})
        base = rl.luminance(rl.hex_rgb('8d8a85'))
        palette = rooms['k:1']['palette']
        self.assertNotEqual(palette, '8d8a85')
        self.assertGreaterEqual(rl.luminance(rl.hex_rgb(palette)) + 1e-3, base * rl.LIFTS['glowing'])
        self.assertNotIn('saturation', rooms['k:1'])  # the region's own stays
        self.assertNotIn('k:2', rooms)  # a bright look lifts nothing in a DARK room
        for family, colour in rl.TINTS.items():
            for palette in ('b0ac98', '6f6d66', 'b9b291'):
                self.assertGreaterEqual(rl.luminance(rl.hex_rgb(rl.nudged(palette, colour))) + 1e-3,
                                        rl.luminance(rl.hex_rgb(palette)), (family, palette))
        self.assertEqual(rl.tint_family('orange-red'), 'red')
        self.assertEqual(rl.tint_family('amber'), 'golden')
        self.assertEqual(rl.tint_family('silver'), '')

    def test_one_room_is_noise(self):
        mm = {1: room([2]), 2: room([1])}
        rooms, report = self.run_plan(mm, {1: reading({'quality': 'dim'}), 2: reading()})
        self.assertEqual(rooms, {})
        self.assertEqual(report['counts']['a place of one room (noise outdoors)'], 1)

    def test_a_source_or_a_glow_waits(self):
        self.assertIsNone(rl.filter_look(reading({'quality': 'dim', 'source': 'torches'})))
        self.assertIsNone(rl.filter_look(reading({'quality': 'glowing', 'tint': 'golden'})))
        self.assertIsNone(rl.filter_look(reading({'quality': 'gloomy'}, basis='guess')))
        self.assertEqual(rl.filter_look(reading({'quality': 'dappled'}))[0], 'dappled')

    def test_open_sky_only(self):
        self.assertFalse(rl.under_open_sky(room([], terrain='INDOORS'), reading()))
        self.assertFalse(rl.under_open_sky(room([], terrain='CITY'), reading()))
        self.assertTrue(rl.under_open_sky(room([], terrain='CITY', sun='SUNDEATH'), reading()))
        self.assertFalse(rl.under_open_sky(room([]), reading(sky='under_rock')))

    def test_a_regions_gloom_wins(self):
        mm = {1: room([2], area='mirk'), 2: room([1], area='mirk')}
        rooms, report = self.run_plan(mm, {1: reading({'quality': 'gloomy'}), 2: reading({'quality': 'gloomy'})},
                                      gloomy=['mirkwood'], area_region={'mirk': 'mirkwood'})
        self.assertEqual(rooms, {})
        self.assertEqual(report['counts']['its region sets gloom already'], 2)


class Shipped(unittest.TestCase):
    def test_bounds(self):
        rooms = json.load(open(LAYER, encoding='utf-8'))['rooms']
        self.assertGreater(len(rooms), 50)
        lamps = 0
        for key, entry in rooms.items():
            self.assertLessEqual(entry.get('gloom', 0.0), 0.30, key)
            if 'saturation' in entry:
                self.assertGreaterEqual(entry['saturation'], rl.SATURATION_FLOOR, key)
                self.assertLessEqual(entry['saturation'], rl.SATURATION_CEILING, key)
            self.assertTrue(entry['note'].startswith('reading (tools/readings_light.py, Y.5)'), key)
            self.assertEqual(set(entry) - {'gloom', 'saturation', 'palette', 'lamp', 'note'}, set(), key)
            lamp = entry.get('lamp')
            if lamp is not None:
                lamps += 1
                self.assertIn(lamp['kind'], ('torch', 'fire', 'campfire', 'lamp', 'fungus', 'lava'), key)
                self.assertEqual(set(lamp) - {'kind', 'from', 'dark', 'evidence'}, set(), key)
                self.assertIn(lamp.get('from', 'north'), rl.SIDES, key)
        self.assertGreater(lamps, 100)


if __name__ == '__main__':
    unittest.main()
