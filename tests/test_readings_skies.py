"""tools/readings_skies.py (TODO Y.8): the proofreading's accepted classes as the shipped layer
data/overlays/readings_skies.json.

Synthetic classes pin what each group writes, the hold on sky and environment until the space review (--with-skies),
the SUNDEATH guard, the reading that no longer says so, and readings.json (Map Editing's A1) winning; the shipped layer
is checked for what it holds since the user's decision of 2026-10-04: skies and environments, none for a room SKY_HELD
keeps back, a note on every room. Also the Y.4 guard that keeps a tree
out of any room under a roof or rock (bake/inputs/sky.py; bake/props/decide.py), over the baked overlay.var.
"""
# reads: world
import contextlib
import gzip
import io
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_skies as rs  # noqa: E402
sys.path.insert(0, ROOT)
from bake.props import decide as rp  # noqa: E402
from bake.props import released  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
from bake.inputs import sky as room_sky  # noqa: E402

LAYER = os.path.join(ROOT, 'data', 'overlays', 'readings_skies.json')


class FakeRR:
    """room_reading's text_hash, stood in for: every reading here is current."""
    @staticmethod
    def text_hash(mm, i):
        return 'h'


def setup(sun=''):
    mm = {1: {'name': 'A Flet', 'flags': {'sundeath': sun}}, 2: {'name': 'A Lake', 'flags': {'sundeath': sun}}}
    index = {'k:1': 1, 'k:2': 2}
    readings = {
        'k:1': {'reader': {'prompt': 'rr-6'}, 'text_hash': 'h',
                'verdicts': {'up_a_tree': [True, 'stated', 'high in the mallorn'], 'sky': ['canopy', 'context']}},
        'k:2': {'reader': {'prompt': 'rr-6'}, 'text_hash': 'h',
                'verdicts': {'sky': ['under_rock', 'stated', 'a vast stone ceiling'], 'indoors': [True, 'implied']}},
    }
    classes = [{'id': 'T2', 'keys': ['k:1']}, {'id': 'I4', 'keys': ['k:2']}]
    return mm, index, readings, classes


class Plan(unittest.TestCase):
    def setUp(self):
        self.saved = rs.rr.text_hash
        rs.rr.text_hash = FakeRR.text_hash

    def tearDown(self):
        rs.rr.text_hash = self.saved

    def test_held_by_default(self):
        mm, index, readings, classes = setup()
        rooms, report = rs.plan(mm, {}, index, readings, classes, {})
        self.assertEqual(rooms['k:1']['up_a_tree'], True)
        self.assertIn('Y.8', rooms['k:1']['note'])
        self.assertNotIn('k:2', rooms)
        self.assertEqual(report['counts']['held: its sky waits for the space review, A2'], 1)

    def test_with_skies(self):
        mm, index, readings, classes = setup()
        rooms, _ = rs.plan(mm, {}, index, readings, classes, {}, with_skies=True)
        self.assertEqual(rooms['k:2'], {'sky': 'underground', 'environment': 'interior', 'note': rooms['k:2']['note']})

    def test_a_sunless_tunnel_up_a_tree_is_drawn_closed_and_keeps_its_sky(self):
        def web(terrain, sun, **named):
            mm, index, readings, _ = setup(sun=sun)
            mm[1].update(name='A Tube of Webs', terrain=terrain)
            rooms, report = rs.plan(mm, {}, index, readings, [{'id': 'S9', 'keys': ['k:1']}], {}, with_skies=True, **named)
            return {f: v for f, v in rooms['k:1'].items() if f != 'note'}, rooms['k:1']['note'], report['counts']
        kept = {'sky': 'open', 'up_a_tree': True}
        for terrain in ('TUNNEL', 'CAVERN'):
            said, note, _ = web(terrain, 'NO_SUNDEATH')
            self.assertEqual(said, dict(kept, look_sky='roofed'), terrain)
            self.assertIn('look only', note)
        self.assertEqual(web('FOREST', 'NO_SUNDEATH')[0], kept)
        self.assertEqual(web('TUNNEL', '')[0], kept)
        self.assertEqual(web('TUNNEL', 'SUNDEATH')[0], kept)
        self.assertEqual(web('TUNNEL', 'NO_SUNDEATH', looked=frozenset({'k:1'}))[0], kept)
        with mock.patch.dict(rs.LID_WAITS, {'k:1': 'test'}):
            said, _, count = web('TUNNEL', 'NO_SUNDEATH')
        self.assertEqual(said, kept)
        self.assertEqual(count['look_sky waits for a picture (LID_WAITS), A8'], 1)

    def test_sundeath_wins(self):
        mm, index, readings, classes = setup(sun='SUNDEATH')
        rooms, report = rs.plan(mm, {}, index, readings, classes, {}, with_skies=True)
        self.assertNotIn('k:2', rooms)
        self.assertEqual(report['counts']['SUNDEATH: the flag wins'], 1)

    def test_readings_json_wins_and_is_reported(self):
        mm, index, readings, classes = setup()
        rooms, report = rs.plan(mm, {}, index, readings, classes, {'k:2': {'sky': 'roofed'}}, with_skies=True)
        self.assertNotIn('k:2', rooms)
        self.assertEqual(report['readings.json says otherwise (for Map Editing)'][0]['key'], 'k:2')

    def test_reading_no_longer_says_so(self):
        mm, index, readings, classes = setup()
        readings['k:1']['verdicts']['up_a_tree'] = [False, 'stated', 'on the ground']
        rooms, report = rs.plan(mm, {}, index, readings, classes, {})
        self.assertNotIn('k:1', rooms)
        self.assertEqual(report['counts']['the reading no longer says so'], 1)


class Trees(unittest.TestCase):
    """ARCH.26: every room with a current reading gets the reading's up_a_tree, true with a note, false without."""
    def setUp(self):
        self.saved = rs.rr.text_hash
        rs.rr.text_hash = FakeRR.text_hash

    def tearDown(self):
        rs.rr.text_hash = self.saved

    def test_every_verdict_written(self):
        mm, index, readings, classes = setup()
        mm[3] = {'name': 'A Glade', 'flags': {}}
        mm[4] = {'name': 'Old Hut', 'flags': {}}
        index.update({'k:3': 3, 'k:4': 4})
        readings['k:2']['verdicts']['up_a_tree'] = [False, 'context']
        readings['k:3'] = {'reader': {'prompt': 'rr-6'}, 'text_hash': 'h', 'verdicts': {'up_a_tree': [True, 'implied', 'a branch']}}
        readings['k:4'] = {'reader': {'prompt': 'rr-5'}, 'text_hash': 'h', 'verdicts': {'up_a_tree': [True, 'stated', 'x']}}
        rooms, report = rs.plan(mm, {}, index, readings, classes, {}, with_skies=True)
        rooms, report = rs.trees(mm, index, readings, {}, rooms, report)
        self.assertEqual(rooms['k:2']['up_a_tree'], False)
        self.assertIn('sky', rooms['k:2'])
        self.assertEqual(rooms['k:3'], {'up_a_tree': True, 'note': rooms['k:3']['note']})
        self.assertIn('ARCH.26', rooms['k:3']['note'])
        self.assertNotIn('k:4', rooms)
        self.assertEqual(report['counts']['up_a_tree: written by its class'], 1)
        self.assertEqual(report['counts']['up_a_tree: reading not current'], 1)

    def test_readings_json_wins(self):
        mm, index, readings, classes = setup()
        rooms, report = rs.trees(mm, index, readings, {'k:1': {'up_a_tree': False}}, {}, {})
        self.assertNotIn('k:1', rooms)
        self.assertEqual(report['readings.json says otherwise (for Map Editing)'][0]['key'], 'k:1')


class Shipped(unittest.TestCase):
    def test_skies_as_decided(self):
        """The user's decision of 2026-10-04: the skies are written, but not for the rooms SKY_HELD keeps back."""
        rooms = json.load(open(LAYER, encoding='utf-8'))['rooms']
        self.assertTrue(rooms)
        skies = {e['sky'] for e in rooms.values() if 'sky' in e}
        self.assertEqual(skies, {'open', 'roofed', 'underground'})
        for key, entry in rooms.items():
            self.assertLessEqual(set(entry) - {'note'}, {'up_a_tree', 'sky', 'environment', 'look_sky'}, key)
            if 'look_sky' in entry:
                self.assertIn('look only', entry['note'], key)
                self.assertNotIn('environment', entry, key)
                if 'sky' in entry:
                    self.assertEqual((entry['sky'], entry['look_sky'], entry['up_a_tree']), ('open', 'roofed', True), key)
                    self.assertNotIn(key, rs.LID_WAITS, key)
                else:
                    self.assertIn(key, rs.LOOK_ONLY_KEYS, key)
            self.assertGreater(len(set(entry) - {'note'}), 0, key)
            if entry == {'up_a_tree': False}:
                continue
            self.assertTrue(entry['note'].startswith('reading (tools/readings_skies.py, '), key)
        trees = [e['up_a_tree'] for e in rooms.values() if 'up_a_tree' in e]
        self.assertTrue(trees)
        self.assertTrue(all(isinstance(value, bool) for value in trees))
        for key in rs.SKY_HELD:
            entry = rooms.get(key, {})
            self.assertNotIn('sky', entry, key)
            self.assertNotIn('environment', entry, key)
class SkyHeld(unittest.TestCase):
    def setUp(self):
        self.saved = rs.rr.text_hash
        rs.rr.text_hash = FakeRR.text_hash

    def tearDown(self):
        rs.rr.text_hash = self.saved

    def test_held_room_keeps_only_up_a_tree(self):
        mm, index, readings, classes = setup()
        readings['k:1']['verdicts']['sky'] = ['roofed', 'implied', 'webs']
        classes.append({'id': 'S13', 'keys': ['k:1']})
        saved = dict(rs.SKY_HELD)
        rs.SKY_HELD['k:1'] = 'test'
        rs.SKY_HELD['k:2'] = 'test'
        try:
            rooms, report = rs.plan(mm, {}, index, readings, classes, {}, with_skies=True)
        finally:
            rs.SKY_HELD.clear()
            rs.SKY_HELD.update(saved)
        self.assertEqual(set(rooms['k:1']) - {'note'}, {'up_a_tree'})
        self.assertNotIn('k:2', rooms)
        self.assertEqual(report['counts']['sky held by place (SKY_HELD), A2'], 1)
        self.assertEqual(report['counts']['sky held by place (SKY_HELD), A6'], 1)


class Run(unittest.TestCase):
    def setUp(self):
        mm, index, readings, _ = setup()
        keys = {i: k for k, i in index.items()}
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.out = os.path.join(folder.name, 'layer.json')
        self.report = os.path.join(folder.name, 'report.json')
        self.classes = os.path.join(folder.name, 'classes.json')
        self.joined = os.path.join(folder.name, 'joined.jsonl')
        with open(self.classes, 'w') as f:
            json.dump([{'id': 'T2', 'keys': ['fp:0123456789ab']}, {'id': 'I4', 'keys': ['local:reading:2']}], f)
        self.join(('fp:0123456789ab', 1, 'A Flet'), ('local:reading:2', 2, 'A Lake'))
        for target, name, value in [(rs.rr, 'load', lambda path: mm), (rs.rr, 'by_key', lambda got: (keys, index)),
                                    (rs.rr, 'stored_readings', lambda dirs: readings),
                                    (rs.rr, 'text_hash', FakeRR.text_hash), (rs, 'decided_by', lambda path: {}),
                                    (rs, 'looked_by', lambda path: frozenset())]:
            patch = mock.patch.object(target, name, value)
            patch.start()
            self.addCleanup(patch.stop)

    def join(self, *rows):
        with open(self.joined, 'w') as f:
            for key, i, name in rows:
                f.write(json.dumps({'key': key, 'id': i, 'name': name}) + '\n')

    def run_tool(self, *extra):
        argv = ['readings_skies.py', '--map=map', '--classes=' + self.classes, '--out=' + self.out,
                '--report=' + self.report, *extra]
        printed = io.StringIO()
        with mock.patch.object(sys, 'argv', argv), contextlib.redirect_stdout(printed):
            rs.main()
        return printed.getvalue()

    def written(self):
        with open(self.out) as f:
            return json.load(f)['rooms']

    def keep(self, rooms):
        with open(self.out, 'w') as f:
            json.dump({'rooms': rooms}, f)
        with open(self.out, 'rb') as f:
            return f.read()

    def test_a_class_under_retired_keys_writes_todays_rooms(self):
        self.run_tool()
        self.assertEqual(self.written()['k:2']['sky'], 'underground')
        self.assertIn('Y.8', self.written()['k:1']['note'])

    def test_a_retired_key_whose_id_now_names_another_room_is_not_followed(self):
        self.join(('local:reading:2', 2, 'Another Room'))
        self.run_tool()
        self.assertNotIn('k:2', self.written())

    def test_a_run_that_would_drop_a_sky_writes_nothing_and_names_the_room(self):
        before = self.keep({'k:2': {'sky': 'underground'}, 'k:9': {'sky': 'open', 'up_a_tree': False}})
        with self.assertRaises(SystemExit) as refused:
            self.run_tool()
        self.assertIn('k:9', str(refused.exception))
        self.assertIn('sky, up_a_tree', str(refused.exception))
        self.assertNotIn('k:2', str(refused.exception))
        with open(self.out, 'rb') as f:
            self.assertEqual(f.read(), before)
        self.assertFalse(os.path.exists(self.report))

    def test_a_dry_run_names_the_rooms_too(self):
        self.keep({'k:9': {'sky': 'open'}})
        self.assertIn('k:9', self.run_tool('--dry-run'))

    def test_a_drop_asked_for_is_written(self):
        self.keep({'k:9': {'sky': 'open'}})
        self.run_tool('--accept-drops')
        self.assertNotIn('k:9', self.written())


class TreesUnderARoof(unittest.TestCase):
    def test_guard(self):
        """No tree in the baked props of any room whose sky (bake/inputs/sky.py, the found layer's record of SkyRule) is a roof
        or rock. A room the terrain alone would roof but the rule leaves open (an orchard MMapper types INDOORS) may grow one."""
        self.assertIn('tree', rp.UNDER_A_ROOF_NOT)
        try:
            path = store_paths.map_path()
        except Exception:
            self.skipTest('no map here')
        if not path or not os.path.exists(path):
            self.skipTest('no map here')
        skies = room_sky.Skies.for_map(rr.load(path))
        ids = {key: i for i, key in skies.keys.items()}
        rooms = released.rooms()
        bad = []
        for key, entry in rooms.items():
            if key not in ids or not room_sky.covered(skies.of(ids[key])):
                continue
            if 'tree' in [rp.kind_of(a['prop']) for a in entry.get('baked_props', ())]:
                bad.append(key)
        self.assertEqual(bad, [], 'trees under a roof or rock')

if __name__ == '__main__':
    unittest.main()
