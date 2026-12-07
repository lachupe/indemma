"""tools/lc_score.py on a hand-made answers file (rules only), and the dollar limit of claude_batch submit."""
# reads: world
import argparse
import io
import json
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import claude_batch  # noqa: E402
import lc_score  # noqa: E402
import readings_land as rl  # noqa: E402

CANYON = ('The canyon walls rise to the north and south. Several broken benches lie on the rocky floor. '
          'A rope hangs above for a climb.')
HOUSE = 'A low hall of stone. A rusted iron gate stands open.'


def rec(key, name, terrain, text, exits=None):
    return {'key': key, 'text_hash': 'h', 'name': name, 'terrain': terrain, 'description': text, 'exits': exits or {}}


INPUTS = {'k:1': rec('k:1', 'Canyon Floor', 'HILLS', CANYON, {'up': {'to_terrain': 'HILLS'}}),
          'k:2': rec('k:2', 'Gatehouse', 'INDOORS', HOUSE), 'k:3': rec('k:3', 'Silent', 'FIELD', 'Grass.')}
ANSWERS = [
    {'key': 'k:1', 'cover': {'base': [['gravel', 1.0, 0.7, 'rocky floor']], 'accents': [], 'state': 'unknown'},
     'form': ['trench_floor', 0.9, 'canyon walls rise'], 'name_facts': {'form': ['trench_floor', 0.95, 'Canyon Floor']},
     'sides': {'n': ['wall', 'canyon', 'high', 0.9, 'to the north and south'], 's': ['drop', 'canyon', 'high', 0.9, 'to the north and south']},
     'rock': ['unknown', None, 0.2, None], 'notice': ['broken benches on rock', 'bench', 'kit', 0.9, 'broken benches lie'],
     'props': [['benches', 'Several', 'broken', 0.9, 'Several broken benches']], 'trees': None,
     'enclosure': ['rock', 'all', 0.7, 'canyon walls rise'], 'ceiling_m': None, 'floor': ['ground', 'unknown', 0.7, 'rocky floor'],
     'way_in': {'u': ['climb', 0.7, 'hangs above for a climb']}},
    {'key': 'k:2', 'floor': ['built_plane', 'rock', 0.7, 'hall of stone'], 'props': [['gate', None, 'rusted iron', 0.9, 'A rusted iron gate']],
     'ceiling_m': [3, 0.4, 'A low hall'], 'notice': ['open rusted gate', 'gate', 'unique', 0.7, 'rusted iron gate stands open']},
]
EXPECTED = [
    {'key': 'k:1', 'name': 'Canyon Floor', 'why': 'w', 'expected': {
        'form': ['trench_floor'], 'name_form': ['trench_floor'], 'cover': ['gravel', 'bare_rock'], 'sides': {'n': ['wall'], 's': ['wall']},
        'amount': ['several'], 'look': ['broken'], 'props': ['bench'], 'enclosure': ['rock'], 'ceiling_m': 'none', 'floor': ['ground'],
        'way_in': {'u': ['climb']}, 'rock': 'none', 'notice': ['kit', 'none'], 'trees_density': 'none', 'state': 'any'}},
    {'key': 'k:2', 'name': 'Gatehouse', 'why': 'w', 'expected': {
        'form': 'none', 'floor': ['built_plane'], 'ceiling_m': [4, 8], 'look': ['rust'], 'amount': 'none', 'notice': ['unique'],
        'cover': 'none'}},
    {'key': 'k:3', 'name': 'Silent', 'why': 'w', 'expected': {'form': ['flat'], 'cover': 'any'}},
]


def make_run(run):
    with open(os.path.join(run, 'manifest.json'), 'w') as f:
        json.dump({'prompt': 'lc-2', 'requests': {'land-0001': {'keys': list(INPUTS)}}, 'inputs': INPUTS}, f)
    os.makedirs(os.path.join(run, 'out'))
    with open(os.path.join(run, 'out', 'land-0001.txt'), 'w') as f:
        f.write(''.join(json.dumps(a) + '\n' for a in ANSWERS))


class Score(unittest.TestCase):
    def scored(self):
        with tempfile.TemporaryDirectory() as run:
            make_run(run)
            return lc_score.score(rl.check_run(run)['answers'], EXPECTED)

    def test_counts_failures_and_silent_rooms(self):
        table, fails, silent, unknown = self.scored()
        self.assertEqual(unknown, {})
        self.assertEqual(silent, ['k:3'])
        got = {(f, k): (e, g) for f, k, _, e, g, _ in fails}
        # exactly three failures: k:1's second side (a drop, not a wall), k:2's ceiling (3 m, outside 4-8), silent k:3's form
        self.assertEqual(sorted((f, k) for f, k, *_ in fails), [('ceiling_m', 'k:2'), ('form', 'k:3'), ('sides', 'k:1')])
        self.assertEqual(got[('sides', 'k:1')], ({'n': ['wall'], 's': ['wall']}, {'n': 'wall', 's': 'drop'}))
        self.assertEqual(got[('ceiling_m', 'k:2')], ([4, 8], 3.0))
        self.assertEqual(got[('form', 'k:3')], (['flat'], 'no answer'))
        self.assertEqual(table['cover']['skip'], 1)
        self.assertEqual(table['name_form'], {'pass': 1, 'fail': 0, 'skip': 0})
        self.assertEqual((table['form']['pass'], table['form']['fail']), (2, 1))
        self.assertEqual(table['floor']['pass'], 2)

    def test_per_field_rules(self):
        a = {'cover': {'base': [['gravel', 0.4, 0.7, 'q'], ['moss', 0.6, 0.7, 'q']], 'accents': [['boulders', 'a few', 0.9, 'q']], 'state': 'growing'},
             'sides': {}, 'props': [['bench', 'three', 'black dragon', 0.9, 'q']], 'name_facts': {}, 'way_in': {'n': ['unknown', 0.2, None]},
             'trees': ['thick', ['pine'], 'old', 'closed', {'n': 'ends'}, 0.9, 'q']}
        self.assertEqual(lc_score.judge('cover', ['moss'], a)[0], 'pass')
        self.assertEqual(lc_score.judge('cover', ['gravel'], a)[0], 'fail')
        self.assertEqual(lc_score.judge('amount', ['few'], a)[0], 'pass')
        self.assertEqual(lc_score.judge('look', ['dragon'], a)[0], 'pass')
        self.assertEqual(lc_score.judge('sides', 'none', a)[0], 'pass')
        self.assertEqual(lc_score.judge('way_in', {'n': ['unknown']}, a)[0], 'pass')
        self.assertEqual(lc_score.judge('way_in', {'n': ['door']}, a)[0], 'fail')
        self.assertEqual(lc_score.judge('way_in', 'none', a)[0], 'pass')
        self.assertEqual(lc_score.judge('trees_species', ['pine', 'oak'], a)[0], 'fail')
        self.assertEqual(lc_score.judge('trees_edge', {'n': ['ends']}, a)[0], 'pass')
        self.assertEqual(lc_score.judge('floor', 'any', a)[0], 'skip')

    def test_lc3_fields(self):
        a = {'cover': {'base': [], 'accents': [['thistles', None, 'whole', 0.9, 'q'], ['roses', None, 'few', 0.9, 'q']],
                       'state': 'unknown'}, 'sides': {}, 'props': [], 'name_facts': {}, 'way_in': {},
             'floor': ['ground', 'unknown', 0.2, None],
             'road': {'surface': ['unknown', 'worn', 0.4, 'q'], 'verge': [['grass', 'both', 0.9, 'q']]}}
        self.assertEqual(lc_score.judge('road_surface', ['unknown'], a)[0], 'pass')
        self.assertEqual(lc_score.judge('road_surface', ['dirt'], a)[0], 'fail')
        self.assertEqual(lc_score.judge('road_surface', 'none', dict(a, road=None))[0], 'pass')
        self.assertEqual(lc_score.judge('road_surface', ['unknown'], dict(a, road=None))[0], 'fail')   # a road room needs its row
        self.assertEqual(lc_score.judge('road_verge', ['grass', 'meadow'], a)[0], 'pass')
        self.assertEqual(lc_score.judge('floor_material', ['unknown'], a)[0], 'pass')
        self.assertEqual(lc_score.judge('floor_material', ['flagstones'], a)[0], 'fail')
        self.assertEqual(lc_score.judge('builder', ['unknown'], a)[0], 'pass')
        self.assertEqual(lc_score.judge('builder', ['dwarven'], dict(a, builder=['dwarven', 0.9, 'q']))[0], 'pass')
        self.assertEqual(lc_score.judge('accent_size', {'thistles': ['whole']}, a)[0], 'pass')
        self.assertEqual(lc_score.judge('accent_size', {'roses': ['patches']}, a)[0], 'fail')

    def test_render_lists_failing_rooms(self):
        text = lc_score.render(*self.scored())
        self.assertIn('field', text.splitlines()[0])
        self.assertIn('k:1 Canyon Floor: expected {"n": ["wall"], "s": ["wall"]}', text)
        self.assertIn('no answer: k:3', text)


class MoneyLimit(unittest.TestCase):
    def test_submit_refuses_above_max_dollars(self):
        with tempfile.TemporaryDirectory() as run:
            for name, body in (('system.txt', 'x' * 4000), ('in.txt', 'y' * 4000)):
                with open(os.path.join(run, name), 'w') as f:
                    f.write(body)
            with open(os.path.join(run, 'requests.jsonl'), 'w') as f:
                f.write(json.dumps({'id': 'r1', 'file': 'in.txt', 'out_tokens': 4000}) + '\n')
            job = {'model': 'claude-sonnet-5-5', 'system_file': 'system.txt', 'max_dollars': 0.001}
            with open(os.path.join(run, 'job.json'), 'w') as f:
                json.dump(job, f)
            a = argparse.Namespace(run=run, only=None, redo=False, limit=0, yes=True, chunk=10)
            out = io.StringIO()
            with redirect_stdout(out):
                self.assertEqual(claude_batch.cmd_submit(a), 1)
            self.assertIn('REFUSED', out.getvalue())
            self.assertFalse(os.path.exists(os.path.join(run, 'state.json')))


if __name__ == '__main__':
    unittest.main()
